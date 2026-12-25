# 《人理修复》第一部

Godot 4.7.2 标准版 · Windows x64 · 初始版本 v0.42.0

这份目录用于私有 Git 仓库。它包含源码、场景、测试、历史记录、预览和九个运行资源包的全部数据。为适应 GitHub 单文件大小限制，动作和音乐分片存放于 asset-parts。无需 Git LFS，无需原游戏或外部素材下载。

## 新对话或首次克隆

先在此目录运行下面的离线命令。Linux 使用 Python 3.11 或更高版本。

~~~sh
python3 tools/repo_assets.py
~~~

在 Windows 上有 Python 启动器时也可以使用下列命令。

~~~powershell
py -3 tools/repo_assets.py
~~~

显示 Verified 9 bundles 后，即可用 Godot 4.7.2 导入 project/project.godot。再次运行同一命令只检查完整性。若本地已有同名文件与清单不符，先把冲突的文件移到仓库外备份，再重新运行。

## 游戏开发

[新对话先读](00-新对话先读.md) · [工程导航](docs/工程导航.md) · [验收记录](docs/验收.md) · [仓库设置](docs/仓库设置.md)

- 编辑入口为 project/project.godot。按需阅读相关脚本与数据，保留原画风、动作、机制和历史版本。
- 安装 Godot 4.7.2 并将命令加入 PATH 后，在此目录运行下列命令导入工程并执行回归测试。

~~~sh
python3 tools/build.py --check
~~~

- 要生成 Windows 成品，请另行安装匹配的 Godot 4.7.2 Windows 导出模板，运行 `python3 tools/build.py --windows`，成品位于 build/Chaldea。仓库中不附带 Godot 编辑器、模板或已编译的 Windows 程序。
- 一般更新只需提交改过的源码和实际变化的资源。仅在更新 actions.pak 或 music.pak 并同步了 project/data/bundles.json 后，执行 `python3 tools/repo_assets.py --split` 更新 asset-parts 中的分片。若分片数量减少，确认后移除多余旧片。
- 个人卡包、存档、密钥、打包输出和本地合并的两个大文件不应提交。每次提交前可在 GitHub Desktop 的 Changes 中核对。
