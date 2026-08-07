# scoop 自身配置

来源:duzyn/scoop-cn 文档(<https://github.com/duzyn/scoop-cn>)
配置文件:`~/.config/scoop/config.json`(即 `C:\Users\<user>\.config\scoop\config.json`)

## scoop config(当前机器实测)

| 配置项 | 值 | 说明 |
|---|---|---|
| `scoop_repo` | `https://gh-proxy.org/https://github.com/ScoopInstaller/Scoop.git` | **换源**:scoop 本体仓库走 gh-proxy 代理(国内加速) |
| `scoop_branch` | `master` | 稳定分支 |
| `aria2-enabled` | `False` | 未启用 aria2 多线程下载加速 |

## bucket

| bucket | 来源 |
|---|---|
| `main` | `https://gh-proxy.org/https://github.com/duzyn/scoop-cn.git`(scoop-cn 镜像,国内加速) |

## 新机器复现命令

```powershell
# 换源(scoop 本体仓库走 gh-proxy)
scoop config scoop_repo https://gh-proxy.org/https://github.com/ScoopInstaller/Scoop.git

# main bucket 用 scoop-cn 镜像
scoop bucket add main https://gh-proxy.org/https://github.com/duzyn/scoop-cn.git
```

> `setup-new-machine.ps1` 会自动执行以上两步,无需手动。
