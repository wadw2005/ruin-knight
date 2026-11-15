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
| `tools/check_constitution.py` | §1 宪法存在与结构、§6 禁用写法、§5 类型标注、§4 命名/目录（含 `autoload/*.gd` 必须注册进 `project.godot`）、§5 日志 `[模块] key=value`、§3 320×180、§8 忽略 `.godot/`——共 **9 项** | 1 | 项目宪法 |
| `tools/check_asset_names.py` | assets/ 全部 PNG：snake_case、禁用词、`_w x h` 尺寸后缀、条带帧宽、目录前缀 | 1 | style-bible §7.3 / 附录 A 第 11 问 |
| `tools/check_imports.py` | assets/ 下 `.import` 与 PNG **双向**配对：ctex 哈希、source_file、uid 唯一、每个 `.import` 有同名 PNG、每个 PNG 有同名 `.import`（漏配即 FAIL）、Lossless/无 mipmap | 1 | assets/README.md §4 |
| `tools/check_palette.py` | Endesga 32 色板、alpha 只有 0/255、1 px `#181425` 外轮廓 | 1 | style-bible §2.1 §2.2 §4.1 |
| `tools/check_art_source.py` | art_source 原图命名、prompts 记录字段、开工六问、报废小节 | 1 | style-bible §10.1 / AGENTS.md |
| `tools/check_appendix_a.py` | 附录 A 十二问：Q1 尺寸 / Q2 色板 / Q3 alpha / Q4 外轮廓 / Q7 脚底 / Q8 条带等宽 / Q11 命名 / Q12 来源 机器判定；Q5 Q6 Q9 Q10 人工项按 `tools/human_signoff.txt` 的数量对账，Q7 的 na 名单读 `tools/appendix_a_na.txt`；扫描集为空时返回 2（`--md` 出逐图表，`--silhouette` 出 Q9 盲测图） | 1（2=环境/空集） | style-bible 附录 A |
| `tools/check_art_metrics.py` | 附录 B 十二项：M1/M4–M9 自动量测；M2 主调石族 / M3 E 读入册截图 `docs/evidence/rk023_l1_art_320x180.png`（**缺图或尺寸≠320×180 直接 FAIL**）；M10 苔鸦首帧多停 = 数据 + 运行时校验，运行时未接线时记 **BLOCKED**；M11 检查点亮起读 `data/props/checkpoint_pillar.tres` 与 `graybox_level.gd` 判 PASS；M12 读 `tools/human_signoff.txt` | 1（2=环境/空集） | style-bible 附录 B |
| `tools/run_checks.py` | 统一入口，按顺序跑上面全部并汇总；子检查 exit 2 记 **ENV（无法判定）** 而不是 FAIL，汇总首行强制打印「未验证 N 条」 | 1=FAIL / 2=ENV | 本文件 |
| `tools/recolor_tiles.py` | 从暖色原件派生冷色 temple 图集（2 张）与 `temple_cold_tileset.tres`；L1 的表层/填充也从这两张图集取格（与 L2 同源像素）；`--check` 比对磁盘漂移，`--tileset` 同时派生 TileSet | 1 | RK-023 配色（`art_source/prompts/temple_tiles_cold_palette.md`） |
| `tools/mkimport.py` | 给缺 `.import` 的 PNG 按 md5/uid 规则补一份（参数块抄现有模板）；`--check` 只校验 | 1 | assets/README.md §4 |
| `tools/check_doc_refs.py` | **文档引用自检**：docs/ 里出现的 `tools/*.py` 必须存在；同一命令片段里的 `--flag` 必须是该脚本真实认得的参数（argparse 与 `"in sys.argv"` 两种写法都认）；反引号里的仓库路径必须存在。豁免逐行登记在 `tools/doc_refs_allow.txt`（历史稿按裁定不改，但必须留痕） | 1（2=空集） | 本文件 §2.1 |
| `tools/compare_golden.py` | **golden 数值回归**：解析 `out/logs/` 里的场景日志，与 `tests/golden/scene_metrics.json` 逐项比对（当前 19 个场景 / 504 个指标）。`--write` 重建基线，默认比对；噪声行（`[perf] t=` 逐秒采样、`[debug] fps=`）与多次取值不同的指标自动排除 | 1（2=缺日志/缺基线） | 本文件 §2.1 |

**没有 `--fast`**（2026-11-15 删除）：它跳过 `check_art_metrics.py`，导致 CI 里附录 B 阈值从未被执行。现在 CI 与本地同一口径，全量跑。为兼容历史文档里的旧命令，参数仍被识别，但只打印「已删除，请全量运行」并以 `2` 退出（`EXIT_ARGS`），不会静默跳过任何检查。

配套的两个数据文件：`tools/human_signoff.txt`（附录 A 人工项签核，行格式 `键 | 日期 | 数量 | 说明`，M12 与 Q5/Q6/Q9/Q10 共用）与 `tools/appendix_a_na.txt`（Q7 免判的图，一行一个 glob）。

### 2.1 护栏：改代码前先钉基准，改完自证没改坏

修 BUG 的风险不是「改错一行」，而是「改了一处、忘了别处」。两道护栏：

**① 数值回归（golden）** —— 基线 `tests/golden/scene_metrics.json`，采集流程：

```
1. 用 godot_run_headless 跑场景（project_path 必须绝对路径），把 stdout/stderr 落盘到
   out/logs/<scene>.log，格式：### stdout … ### stderr …；同时写 out/logs/_manifest.json
   记录每个场景的 scene / exit_code（脚本不启动 Godot，因为 shell 启 Godot 会被沙箱拦
   user:// 写入，见 docs/bugs.md §0）。
2. 初次或用新的全绿状态重建基线：py -3.12 tools/compare_golden.py --write
3. 每次改完再采集一次到新目录：py -3.12 tools/compare_golden.py --logs out/logs2
```

场景清单 19 个：11 个 `scenes/tests/*`（`feel_test` 需 `--quit-after`）+ `l1_graybox` / `test_room` / `l2_temple` / `player` / `parallax_bg` / `mossguard` / `boss` / `hello`。
指标涵盖跳跃（`v0=320.0`、`apex frames=21 height=56.1`、`land vy=402.3`）、三段攻击（`damage=8/9/18`、`combo_window=0.20`）、L1 通关（`frames=2108 x=3132.9 goal=true respawns=0`）、道具与检查点、动画表（各层动画数）、生成器 dry-run 结果等。

**② 文档引用回归** —— `tools/check_doc_refs.py`，CI 第二步（`run_checks` 仍保持 7 项口径，历史记录不回改）。它拦的正是 A 组出现过的尾巴：`--fast` 删了文档还写、证据图目录改名后引用没跟、生成器改成 dry-run 后文档仍教人直接写盘。

## 3. 常用命令

```bash
# 提交前：全量（含附录 A 与初值度量）
py -3.12 tools/run_checks.py

# 单独跑
py -3.12 tools/check_asset_names.py
py -3.12 tools/check_imports.py
py -3.12 tools/check_palette.py --strict --quiet
py -3.12 tools/check_art_source.py --strict --quiet
py -3.12 tools/check_appendix_a.py --md out/appendix_a_table.md
py -3.12 tools/check_appendix_a.py --silhouette docs/evidence/appendix_a_silhouettes.png
py -3.12 tools/check_art_metrics.py --screenshot docs/evidence/rk023_l1_art_320x180.png

# 文档引用自检（CI 第二步与本地同跑）
py -3.12 tools/check_doc_refs.py

# golden 数值回归（先采集日志到 out/logs，再比对；--write 重建基线）
py -3.12 tools/compare_golden.py
py -3.12 tools/compare_golden.py --write

# 冷色瓦片（RK-023 配色）：派生 / 补 .import / 漂移检查
py -3.12 tools/recolor_tiles.py --tileset
py -3.12 tools/mkimport.py
py -3.12 tools/recolor_tiles.py --tileset --check
```

附录 A 的人工项（Q5 高光方向 / Q6 无地面投影 / Q9 剪影 2 秒 / Q10 颜色语义）
不在脚本里判否，签核栏在 `docs/rk023_audit.md`（步骤 6 生成）；脚本按 `tools/human_signoff.txt`
记的数量与实扫张数对账，数量不符或文件名缺失即 FAIL。
附录 B 的 M2/M3（A+B ≥70%、E ≤5%）按截图口径，默认读入库件
`docs/evidence/rk023_l1_art_320x180.png`；**截图缺失或尺寸不是 320×180 直接 FAIL**
（旧行为是记 PENDING 仍打印 PASS，已于 2026-11-15 修掉）。
M10（苔鸦 telegraph 首帧多停）在运行时接线前记 **BLOCKED**：不影响退出码，但会在汇总首行
强制打印「未验证 N 条」并登记 `docs/bugs.md`，避免「绿但没验证」。

退出码约定：`0` 通过（含 BLOCKED 未验证项）、`1` 有不合规、`2` 参数或环境错误（缺依赖、找不到目录、扫描集为空）。
`run_checks.py` 把子检查的 `2` 汇总为 ENV，并以 `2` 退出；子检查缺脚本算 FAIL（`1`）。

## 4. CI

`.github/workflows/constitution.yml` 在 ubuntu + Python 3.12 上：

1. `pip install -r tools/requirements.txt`
2. `python tools/run_checks.py`（**全量**，含附录 B 初值度量）
3. `python tools/check_doc_refs.py --quiet`（文档引用自检；不并入 run_checks，保持其 7 项口径）

即与本地全量完全同口径，避免「本机过、CI 不过」。2026-11-15 之前 CI 跑的是
`--fast`（跳过度量），附录 B 的阈值在 CI 里从未执行过——这是 B-05。

注意：CI 环境里 `docs/evidence/` 的入册截图必须存在，否则 M2/M3 直接 FAIL；
它是入库文件，新克隆自带，不需要重新截图。

## 5. 新克隆自证

提交后（等价新克隆内容）：

```bash
git archive HEAD | tar -x -C out/verify/clone_check
cd out/verify/clone_check
py -3.12 tools/run_checks.py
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
py -3.12 tools/run_checks.py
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
