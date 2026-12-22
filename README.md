# 基于神经网络的低轨卫星上行时频异步多用户 MIMO 接收算法设计

北京邮电大学本科毕业设计的私有迁移副本。先读 [交接说明](context/HANDOVER.md) 和 [工作约定](AGENTS.md)。目前可运行单用户理想链路。

## 在仓库根目录复现

本次复测使用 Windows、Python 3.9.1、NumPy 1.26.4。在装有 Python 3.9 至 3.12 的 Windows 电脑上可使用以下 PowerShell 命令。Linux 环境将解释器路径改为 `.venv/bin/python`。

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -B code/run_single_user.py --seed 42
.\.venv\Scripts\python.exe -B code/run_single_user.py --seed 2026
```

两次均应为 0 / 1152 误码。不同平台的浮点误差允许略有差异。环境文件只覆盖主仿真。原任务书辅助脚本另需 python-docx，含原电脑路径，运行前先检查输入输出。两份 MATLAB 信道脚本分别涉及 5G Toolbox 和 QuaDRiGa，迁移时未执行。

## 文件导航

- [实验记录](毕设实验记录.md) 和 [调研笔记](毕设文献调研笔记-第一轮.md) 保留原文。代码在 [code](code/)，根目录有参考论文、MATLAB 脚本、校院文件和任务书。
- [任务书版本](output/任务书/) 与 [制作中间文件](tmp/) 均保留，包含渲染图和检查材料。
- [项目背景](context/PROJECT.md) · [偏好](context/MEMORY.md) · [进度](context/PROGRESS.md) · [决策](context/DECISIONS.md) · [待办](context/TODO.md) · [对话索引](context/history/README.md)
- [原始文件校验清单](context/manifest.csv) 记录迁移时相对路径、字节数和 SHA-256。后续正常修改会使哈希变化。

仅限获授权的私人使用。任务书及部分渲染图含身份信息，论文原文涉及使用许可。对外分享前另行检查。
