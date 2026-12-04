# Defilade 单位上限解锁（MenCap）

把 **Defilade Demo** 里玩家阵营能招募的人数上限，默认的 **120** 更改到了 **240**。

## 适用版本

| 项 | 值 |
|---|---|
| 游戏 | Defilade Demo（Steam AppID **5592220**） |
| 已验证版本 | `v0.1.212`，Steam buildid **27136715** |
| 平台 | Windows |
| 需要 | 游戏目录里已有 mod 加载器（见「前置条件」） |

新版本游戏大概率仍然可用。失效时会静默不生效，不会造成游戏损坏 —— 具体看日志。

## 前置条件

这个 mod 本身不包含 mod 加载器。它依赖社区已有的 `avrt.dll` 加载器。

怎么判断自己有没有加载器：看 `游戏目录` 下有没有 `avrt.dll`（约 15 KB，和 `Defilade.exe` 同级）。

本仓库不附带 `avrt.dll`，也不转分发它。

加载器的源码是公开的（`zh_avrt.c` + `avrt.def`），在
[`VannilaCat/Defilade-Community-Mods`](https://github.com/VannilaCat/Defilade-Community-Mods) 仓库内；
编译好的 DLL 随该项目的 Release 压缩包分发。

## 安装

1. 完全退出游戏
2. 把仓库里的 **`mencap` 文件夹**整个复制到 `游戏目录\mods\` 下（与 `Defilade.exe` 同级的那个 `mods` 文件夹）
   - 复制完应该是 `游戏目录\mods\mencap\main.gd` 和 `mod.cfg`
   - 注意是复制 `mencap` 这一层文件夹，不是把里面的文件单独掏出来
3. 从 Steam 正常启动游戏

### 确认是否生效

本 mod 不添加任何游戏内界面。

游戏左下角显示的是**当前人力总和**（你现在有多少人），它不显示上限是多少。所以装上本 mod 之后，界面上不会出现「/240」这类标记。

两种确认方式：

**方式一：自己用兵营招募**

把人一直招到 120 个以上。原版到 120 就停止，装上本 mod 后可以继续往上招。

**方式二：看日志**

```
%APPDATA%\Godot\app_userdata\Defilade\logs\godot.log
```

搜 `[mencap]`，正常会看到这两行：

```
[mencap] 已加载：目标上限 240
[mencap] 启动：120 → 240 已生效（第 1 次）
```

从主菜单进对局、或对局重开时，还会各多一行 `进入新场景：… 已生效（第 N 次）`。这是每次场景切换重新确认一次，防止上限被游戏重置。

搜不到任何 `[mencap]` 行说明 mod 没被加载，见下文「没有生效的情况」。

## 配置

打开 `mods\mencap\mod.cfg`，改这一行：

```ini
cap=240
```

| 项 | 说明 |
|---|---|
| 已实测 | 240 |
| 低于 120 | 未测试，能不能生效未知 |
| 高于 240 | 未测试，上限未知 |
| 填了极端值 | 数字会被夹到 1 ~ 5000 之间再交给游戏（这是 mod 代码的行为，不代表游戏一定接受） |
| 默认 | 240 |
| 建议 | 240（两倍） |
| 生效 | 下次启动游戏 |

`mod.cfg` 里有一行 `enabled=true`。这个字段由 `avrt.dll` 加载器读取，不是本 mod 读的：改成 `enabled=false` 后，加载器会跳过这个 mod。

> 关于载具：载具是否占用这个额度，未实测。兵营里能看到每种载具需要多少人力，以那里为准。

## 卸载

请确保游戏已退出，后台无进程。

删除 `游戏目录\mods\mencap\` 整个文件夹即可。

## 没有生效的情况

打开日志：

```
%APPDATA%\Godot\app_userdata\Defilade\logs\godot.log
```

搜索 `[mencap]`，会有下面几种结果：

| 日志内容 | 含义 |
|---|---|
| `[mencap] 已加载：目标上限 240` + `启动：120 → 240 已生效（第 1 次）` | 正常 |
| `读不到 res://scripts/logistics/men_cap.gd —— 游戏可能改版了` | 游戏改了脚本路径 |
| `men_cap.gd 里没有 limit/set_limit —— 游戏可能改版了` | 游戏改了方法名 |
| `无法实例化 men_cap.gd` | 类的构造函数变了 |
| `未能生效。改前 X，请求 Y，新实例读回 Z` | 值写进去了但游戏不接受，把 X/Y/Z 报给作者 |
| 完全没有 `[mencap]` 行 | mod 没被加载。依次检查：`mod.cfg` 里 `enabled` 是不是 `false`、`mods\mencap\main.gd` 层级对不对、`main.gd` 是否跟着复制过来了、游戏目录下有没有 `avrt.dll` |

## 原理

游戏里有一个类 `res://scripts/logistics/men_cap.gd`，默认上限写死为 **120**（试玩版限制）。

这个 mod 在启动时载入该类，创建一个实例，调用它的 `set_limit()` 改成相应的数字。
因为上限存在类级别的位置，游戏自己创建的所有实例读到的都是新值。

本 mod 不修改任何游戏文件、不注入进程。

## 已知限制

只影响本地单人（遭遇战 / 单人战役），联机未测试。
这是试玩版的限制解除。请注意这是 DEMO 版本的 MOD。

## 风险与免责

- 本 mod 为纯本地、数值修改，不改动存档、不改游戏本体资源、不对外联网
- 你仅应该给自己使用，同时不要贸然尝试在多人联机的时候装载
- 使用本 mod 造成的一切后果由使用者自行承担

## 致谢与声明

### 依赖的加载器

本 mod 依赖 `avrt.dll` mod 加载器，它由 **香草的萌物主（VannilaCat）** 开发并随其
[Defilade 社区 MOD 与汉化](https://github.com/VannilaCat/Defilade-Community-Mods) 项目分发。
本仓库不包含、不转分发该加载器。感谢作者把它的源码公开。

### 技术说明

本 mod 在开发过程中参考了 Defilade 社区已公开的 mod 实现思路
（如 [`yzgwowcn/defilade-assist`](https://github.com/yzgwowcn/defilade-assist)），
但不包含该项目任何代码，全部逻辑为本项目独立实现。

### 声明

- 本项目为玩家自制作品，与 RB Games（游戏开发者）及上述加载器作者均无隶属或合作关系
- 未获得任何一方的官方认可或背书
- 不暗示任何一方对本项目的功能、稳定性或使用后果负责

## 许可

见 [LICENSE](LICENSE)。

本项目永久免费。任何付费渠道均为未经授权的倒卖，欢迎举报。
