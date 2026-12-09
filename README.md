<p align="center">
  <img src="design/ziyou/png/app-icon-256.png" alt="字游" width="128">
</p>

<h1 align="center">字游 Zyo</h1>

<p align="center">
  边打字边翻译的 macOS 输入法 · 完全离线<br>
  <em>A macOS input method that translates as you type — fully offline, powered by Apple Translation.</em>
</p>

<p align="center">
  <a href="https://github.com/owenuone/Zyo/releases/latest">下载</a> ·
  <a href="#使用">使用</a> ·
  <a href="#从源码编译">从源码编译</a>
</p>

打拼音时，候选窗第一行是候选词，第二行是**当前高亮候选的实时译文**。选候选就上屏中文，选译文就上屏外语。

<p align="center">
  <img src="docs/images/demo.gif" alt="边打字边翻译演示：打拼音出英文，单按 Shift 后打英文出中文" width="640">
</p>

<p align="center">
  <img src="docs/images/candidates-light.png" alt="选择候选词" width="440">
  <img src="docs/images/translation-dark.png" alt="选择译文" width="440">
</p>

## 特性

- **实时两行候选**：只翻译当前高亮的候选，切换高亮译文跟着变
- **完全离线**：翻译使用 macOS 自带的 Apple Translation，输入内容不离开本机
- **全拼 / 双拼 / 五笔**：基于 [librime](https://github.com/rime/librime) 和 [雾凇拼音](https://github.com/iDvel/rime-ice)，支持全拼（自带简拼，如 `nh` → 你好）、小鹤 / 微软 / 自然码双拼，以及五笔 86、五笔 98、新世纪五笔（`z` 键拼音反查）
- **整句翻译**：选中的词先攒成整句，拼完一起翻译、一起上屏（可在设置中关闭）
- **双向翻译**：单按 Shift 在 中文 → 外语 和 外语 → 中文 之间切换
- **18 种外语**：英、德、法、西、意、葡、荷、波兰、土耳其、印尼、越南（双向）；日、韩、俄、乌克兰、阿拉伯、泰、印地（仅 中文 → 外语）
- **中英切换**：和系统输入法一样，短按 Caps Lock 在字游和 ABC 之间切换
- **词库自动更新**：每天在后台更新雾凇拼音词库
- 键盘和鼠标都能选，深色 / 浅色外观自动适配

## 安装

需要 **Apple Silicon** 和 **macOS 26** 或更高版本。

1. 从 [Releases](https://github.com/owenuone/Zyo/releases/latest) 下载 `Zyo-<版本>.zip`，双击解压
2. 打开「**安装字游**」，点「立即安装」，输入管理员密码。字游会装到 `/Library/Input Methods`
   - 安装器没有经过 Apple 公证，第一次打开会提示「无法验证开发者」：到 **系统设置 → 隐私与安全性**，在「安全性」下方点「仍要打开」，再输入一次密码确认（之后点「立即安装」还会再要一次密码，属正常）
3. **启用输入法**：安装过程中系统设置会弹出「允许"安装字游"启用"字游"？」，点「**允许**」，装完即可打字，无需注销
   - 如果点了「不允许」或跳过：注销重新登录一次，再到 系统设置 → 键盘 → 输入法 → 编辑 → `+` → 简体中文 → **字游**（英文系统下显示为 Zyo）手动添加
4. **下载离线语言包**：菜单栏输入法图标 → 设置… → 翻译语言，点击「下载」

安装时会编译词库，约 10 秒。卸载也用「安装字游」，点「直接卸载」。

> **请打开** 系统设置 → 键盘 → 输入法 → 编辑 里的「使用大写锁定键切换"ABC"输入法」，Caps Lock 中英切换由这个系统选项实现。长按 Caps Lock 是大写锁定，期间系统固定使用 ABC，再短按一次关掉大写锁定即可回到字游。

## 使用

| 按键 | 作用 |
|------|------|
| `1`–`6` / `Space` | 选择候选词（开启「整句翻译」时先进入整句，拼完后再按 `Space` 上屏） |
| `←` / `→` | 切换高亮候选，译文随之更新 |
| `-` / `=` | 翻页 |
| `↓` / `Tab` | 选中译文行，再按 `Space` / `Enter` 上屏译文 |
| `↑` | 从译文行回到候选行 |
| `Enter` | 上屏当前整句和高亮候选 |
| `Backspace` | 删除一个字母；拼音选完后删除整句的最后一个字 |
| `Esc` | 在候选行取消输入；在译文行回到候选行 |
| 单按 `Shift` | 切换翻译方向（中文 → 外语 ⇄ 外语 → 中文） |
| `Caps Lock` | 短按在字游和 ABC 之间切换（需打开系统选项，见上）；正在输入时先把原样字母上屏 |

鼠标点击候选词或译文行也可以直接上屏。

输入方案、整句翻译和外语在 **菜单栏输入法图标 → 设置…** 中选择。

## 已知限制

- 外语 → 中文 方向只能输入 ASCII 字母，带重音的字符（é、ü、ñ）和越南语声调无法输入
- 日、韩、俄等非拉丁字母语言的 外语 → 中文 方向按 英语 → 中文 处理
- Apple 按语言组打包翻译模型，换到不同组的外语时，系统可能要求重新下载中文
- 密码输入框中 macOS 会禁用第三方输入法

## 隐私

翻译全部在本机完成。唯一的联网操作是每天从 GitHub 下载雾凇拼音词库，不发送任何输入内容。

## 卸载

```bash
killall Zyo; sudo rm -rf /Library/Input\ Methods/Zyo.app
rm -rf ~/Library/Application\ Support/Zyo ~/Library/Logs/Zyo
```

然后在 系统设置 → 键盘 → 输入法 中移除字游。从源码安装的也可以用 `make uninstall` 代替第一行。

## 从源码编译

需要 [Homebrew](https://brew.sh) 和 Xcode Command Line Tools（`xcode-select --install`），不需要完整的 Xcode。

```bash
brew install librime
git clone https://github.com/owenuone/Zyo.git
cd Zyo
make install
```

`make install` 会下载雾凇拼音和五笔词库、编译、安装到 `/Library/Input Methods/`（需要管理员密码），并预先编译词库。

```bash
make build      # 编译并组装 build/Zyo.app
make install    # 安装并重启输入法进程
make test       # 运行单元测试
make dist       # 打包自带依赖的分发版 build/Zyo-<版本>.zip
make log        # 查看实时日志
```

## 致谢

- [librime](https://github.com/rime/librime)：Rime 输入法引擎（BSD-3-Clause）
- [雾凇拼音 rime-ice](https://github.com/iDvel/rime-ice)：词库与输入方案（GPL-3.0）
- [极点五笔 86 rime-wubi86-jidian](https://github.com/KyleBing/rime-wubi86-jidian)：五笔 86 方案与词库（Apache-2.0）
- [rime-wubi98](https://github.com/lotem/rime-wubi98)：五笔 98 方案与词库（GPLv3）
- [wubi06_rime](https://github.com/byujiang/wubi06_rime)：新世纪五笔词库（GPL-3.0）
- Apple Translation：离线翻译

## 许可证

字游自己的代码采用 [MIT](LICENSE)。

**名称与品牌素材除外**：「字游」「Zyo」名称，以及 App 图标、菜单栏图标、吉祥物和表情（`design/`、`Resources/AppIcon.icns`、`Resources/icon.tiff`）保留所有权利，不在 MIT 授权范围内。介绍、评测或链接本项目时可以使用；原样转发官方发布的安装包也可以。fork 或衍生项目请换用其他名称和图标，以免用户误认为是字游官方版本。

安装包里附带的第三方组件各自保留原许可证：雾凇拼音、五笔 98、新世纪五笔的方案和词库为 GPL-3.0，极点五笔 86 为 Apache-2.0，librime 及其插件为 BSD-3-Clause。词库是 librime 运行时读取的数据文件，不与字游的代码链接。完整清单和版权声明见 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)。
