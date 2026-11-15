# 工具与自检（RK-023 入库检查）

本文件固定「用哪个 Python」和「跑哪些检查」，新克隆照此执行即可复现。
规则来源：`docs/style-bible.md` §7.3（命名）、附录 A（单张图 12 问）、
`assets/README.md` §4（导入口径）、`docs/backlog.md` RK-023。

## 1. 解释器（必须固定）

系统 `python`（3.15）**没有 numpy**，直接跑 `check_palette.py` 会
`ModuleNotFoundError`。下面两个解释器实测可用，二选一：

| 解释器 | 路径 | 实测版本 |
|---|---|---|
| Python 3.12（推荐） | `py -3.12` | numpy 2.1.2 / Pillow 11.0.0 |
| DSH 自带 Python | `C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe` | numpy 2.3.5 / Pillow 12.3.0 |

装依赖（3.12）：

```bash
py -3.12 -m pip install -r tools/requirements.txt
```

`check_palette.py` 在缺 numpy 时会打印可照做的提示并返回 2，不再抛裸异常。
以下命令示例统一写 `py -3.12`；用 DSH 自带 Python 时把 `py -3.12` 换成该 exe 的完整路径。

## 2. 脚本清单

| 脚本 | 检查什么 | 失败退出码 | 对应规则 |
|---|---|---|---|
| `tools/check_constitution.py` | §6 禁用写法、§5 类型标注、§4 命名/目录、日志前缀、320×180 | 1 | 项目宪法 |
| `tools/check_asset_names.py` | assets/ 全部 PNG：snake_case、禁用词、`_w x h` 尺寸后缀、条带帧宽、目录前缀 | 1 | style-bible §7.3 / 附录 A 第 11 问 |
| `tools/check_imports.py` | assets/ 全部 `.import`：ctex 哈希、source_file、uid 唯一、PNG 配对、Lossless/无 mipmap | 1 | assets/README.md §4 |
| `tools/check_palette.py` | Endesga 32 色板、alpha 只有 0/255、1 px `#181425` 外轮廓 | 1 | style-bible §2.1 §2.2 §4.1 |
| `tools/check_art_source.py` | art_source 原图命名、prompts 记录字段、开工六问、报废小节 | 1 | style-bible §10.1 / AGENTS.md |
| `tools/check_appendix_a.py` | 附录 A 十二问：Q1 尺寸 / Q2 色板 / Q3 alpha / Q4 外轮廓 / Q7 脚底 / Q8 条带等宽 / Q11 命名 / Q12 来源 机器判定；Q5 Q6 Q9 Q10 人工签核占位（`--md` 出逐图表，`--silhouette` 出 Q9 盲测图） | 1 | style-bible 附录 A |
| `tools/check_art_metrics.py` | 附录 B 十二项：帧画布 / 色数 / 纯白块 / 明度差 / 危险色分块 / 层次饱和度自动量测；主调石族与 E 需 `--screenshot` 实机截图 | 1 | style-bible 附录 B |
| `tools/run_checks.py` | 统一入口，按顺序跑上面全部并汇总 | 1 | 本文件 |
| `tools/recolor_tiles.py` | 从暖色原件派生冷色 temple 图集（2 张）与 `temple_cold_tileset.tres`；L1 的表层/填充也从这两张图集取格（与 L2 同源像素）；`--check` 比对磁盘漂移，`--tileset` 同时派生 TileSet | 1 | RK-023 配色（`art_source/prompts/temple_tiles_cold_palette.md`） |
| `tools/mkimport.py` | 给缺 `.import` 的 PNG 按 md5/uid 规则补一份（参数块抄现有模板）；`--check` 只校验 | 1 | assets/README.md §4 |

`run_checks.py --fast` 跳过 `check_art_metrics.py`（最慢的度量），CI 用它。

## 3. 常用命令

```bash
# 提交前：全量（含附录 A 与初值度量）
py -3.12 tools/run_checks.py

# CI / 快速
py -3.12 tools/run_checks.py --fast

# 单独跑
py -3.12 tools/check_asset_names.py
py -3.12 tools/check_imports.py
py -3.12 tools/check_palette.py --strict --quiet
py -3.12 tools/check_art_source.py --strict --quiet
py -3.12 tools/check_appendix_a.py --md out/verify/appendix_a_table.md
py -3.12 tools/check_art_metrics.py --screenshot out/verify/rk023_l1_art.png

# 冷色瓦片（RK-023 配色）：派生 / 补 .import / 漂移检查
py -3.12 tools/recolor_tiles.py --tileset
py -3.12 tools/mkimport.py
py -3.12 tools/recolor_tiles.py --tileset --check
```

附录 A 的人工项（Q5 高光方向 / Q6 无地面投影 / Q9 剪影 2 秒 / Q10 颜色语义）
不在脚本里判否，签核栏在 `docs/rk023_audit.md`（步骤 6 生成）。
附录 B 的 M2/M3（A+B ≥70%、E ≤5%）按截图口径，须传 `--screenshot`；
未给截图时状态为 PENDING 而不是 PASS。

退出码约定：`0` 通过、`1` 有不合规、`2` 参数或环境错误（缺依赖、找不到目录）。

## 4. CI

`.github/workflows/constitution.yml` 在 ubuntu + Python 3.12 上：

1. `pip install -r tools/requirements.txt`
2. `python tools/run_checks.py --fast`

即与本地 `--fast` 完全同口径，避免「本机过、CI 不过」。

## 5. 新克隆自证

提交后（等价新克隆内容）：

```bash
git archive HEAD | tar -x -C out/verify/clone_check
cd out/verify/clone_check
py -3.12 tools/run_checks.py --fast
```

提交前（把「工作区将要提交的内容」当克隆，含未跟踪但不忽略的新文件）：

```bash
py -3.12 - <<'PY'
import subprocess, shutil, pathlib
files = subprocess.run(['git','ls-files','-z','--cached','--others','--exclude-standard'],capture_output=True).stdout.decode()
dest = pathlib.Path('out/verify/clone_check')
shutil.rmtree(dest, ignore_errors=True)
for rel in [p for p in files.split(chr(0)) if p]:
    src = pathlib.Path(rel)
    if src.is_file():
        dst = dest / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
PY
cd out/verify/clone_check
py -3.12 tools/run_checks.py --fast
```

2026-11-15 实测（616 个文件）：7 项全 PASS，`EXIT=0`；`imports` 会提示「126 个 ctex 暂不存在」——`.godot/` 不入库，首次用编辑器打开会自动导入，属预期。

`out/` 被 git 忽略，所以新克隆里只有 `tools/`、`assets/`、`docs/` 等入库文件——
这正是「入库检查必须能跑」的意思。历史上放在 `out/rk018/` 的
`audit_names.py` / `check_imports.py` 已分别升级为
`tools/check_asset_names.py` 与 `tools/check_imports.py`。

## 6. 常见故障

| 症状 | 原因 | 处理 |
|---|---|---|
| `ModuleNotFoundError: numpy` | 用了系统 python 3.15 | 用 `py -3.12`，或 `pip install -r tools/requirements.txt` |
| `.import` 哈希不符 | PNG 改名后没让 Godot 重新导入 | 编辑器里重新导入（或删 `.godot/imported` 后打开项目），.import 随 PNG 成对提交 |
| ctex 目标不存在提示 | `.godot/` 不入库 | 属正常，首次打开项目自动导入 |
