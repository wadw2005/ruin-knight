#!/usr/bin/env bash
# tools/collect_ci_logs.sh — CI「golden 快照校验」步的场景日志采集（Linux/bash）。
# 本机采集一律走 godot_* 工具（shell 启 Godot 会被文件沙箱拦 user:// 写入，见 docs/bugs.md 第 0 节）；
# 本脚本只在 CI 的 Linux runner 上跑（tools.md §4 登记）。
#
# 33 §7.9 ①：CI 在 headless 环境重采 golden 场景，再与 CI 快照基线
# tests/golden/ci_scene_metrics.json 逐键比对（compare_golden.py --baseline）。
#
# 行为：
# - 场景集 = tests/golden/scene_metrics.json 的 scenes 键，排除 scenes/tests/art_full_test.tscn
#   （headless 无 GPU，帧率无意义；本地基线里它由窗口采集）。
# - 每个场景：$GODOT_CMD --headless --path <repo> <scene> [--quit-after 600]。
#   scenes/tests/ 下的测试场景自带退出逻辑；其余场景（hello / player / boss / …）与
#   feel_test 不自动退出，加 --quit-after 600（帧数上限，与本地重采同口径）。
# - 日志落 out/logs/<场景名>.log：### stdout 与 ### stderr 两段分隔（与 compare_golden /
#   stamp_logs 的解析一致）；文件名 = 场景路径去掉 scenes/ 前缀、/ 换成 __、.tscn 换 .log。
# - 同时写 v1 _manifest.json（scene / exit_code / log），stamp_logs.py 随后升级为 v2。
# - 任一场景退出码非 0 → 立即 exit 1（已落盘的部分日志保留，便于排查）。
# - GODOT_CMD 环境变量可覆盖引擎命令（默认 godot；CI 安装 step 已把引擎放进 PATH），
#   桩验证时指向一个打印示例指标并 exit 0 的脚本。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASELINE="$ROOT/tests/golden/scene_metrics.json"
LOGS_DIR="$ROOT/out/logs"
GODOT_CMD="${GODOT_CMD:-godot}"
EXCLUDED_SCENE="scenes/tests/art_full_test.tscn"

if ! command -v "$GODOT_CMD" >/dev/null 2>&1; then
  echo "[collect_ci_logs] 找不到引擎命令：$GODOT_CMD（用 GODOT_CMD 环境变量指定）" >&2
  exit 1
fi
if [[ ! -f "$BASELINE" ]]; then
  echo "[collect_ci_logs] 基线不存在：$BASELINE" >&2
  exit 1
fi

SCENES="$(python3 - "$BASELINE" "$EXCLUDED_SCENE" <<'PY'
import json, sys
baseline, excluded = sys.argv[1], sys.argv[2]
with open(baseline, encoding="utf-8") as fh:
    data = json.load(fh)
scenes = data.get("scenes")
if not isinstance(scenes, dict) or not scenes:
    sys.exit("scenes 缺失或为空")
for scene in scenes:
    if scene != excluded:
        print(scene)
PY
)"

rm -rf "$LOGS_DIR"
mkdir -p "$LOGS_DIR"
CODES_FILE="$LOGS_DIR/.codes.tsv"
: > "$CODES_FILE"

for scene in $SCENES; do
  log_name="$(printf '%s' "$scene" | sed -e 's#^scenes/##' -e 's#/#__#g' -e 's#\.tscn$#.log#')"
  args=(--headless --path "$ROOT" "$scene")
  case "$scene" in
    scenes/tests/feel_test.tscn)
      args+=(--quit-after 600) ;;
    scenes/tests/*)
      ;;  # 测试场景自带退出逻辑
    *)
      args+=(--quit-after 600) ;;
  esac
  stdout_tmp="$(mktemp)"
  stderr_tmp="$(mktemp)"
  set +e
  "$GODOT_CMD" "${args[@]}" >"$stdout_tmp" 2>"$stderr_tmp"
  code=$?
  set -e
  {
    printf '%s\n' "### stdout"
    cat "$stdout_tmp"
    printf '%s\n' "### stderr"
    cat "$stderr_tmp"
  } > "$LOGS_DIR/$log_name"
  rm -f "$stdout_tmp" "$stderr_tmp"
  printf '%s\t%s\n' "$scene" "$code" >> "$CODES_FILE"
  echo "[collect_ci_logs] $scene exit=$code -> out/logs/$log_name"
  if [[ "$code" -ne 0 ]]; then
    echo "[collect_ci_logs] 场景退出码非 0（$code），终止采集" >&2
    exit 1
  fi
done

python3 - "$LOGS_DIR" "$CODES_FILE" <<'PY'
import json, sys
logs_dir, codes_file = sys.argv[1], sys.argv[2]
codes = {}
with open(codes_file, encoding="utf-8") as fh:
    for line in fh:
        line = line.rstrip("\n")
        if not line:
            continue
        scene, code = line.split("\t", 1)
        codes[scene] = int(code)
manifest = []
for scene, code in codes.items():
    log_name = scene[len("scenes/"):].replace("/", "__")
    if log_name.endswith(".tscn"):
        log_name = log_name[:-5]
    log_name += ".log"
    manifest.append({"scene": scene, "exit_code": code, "log": log_name})
with open(logs_dir + "/_manifest.json", "w", encoding="utf-8") as fh:
    json.dump(manifest, fh, ensure_ascii=False, indent=2)
    fh.write("\n")
PY
rm -f "$CODES_FILE"

SCENE_COUNT="$(python3 - "$LOGS_DIR/_manifest.json" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    print(len(json.load(fh)))
PY
)"
echo "[collect_ci_logs] 完成：$SCENE_COUNT 个场景 -> $LOGS_DIR"
