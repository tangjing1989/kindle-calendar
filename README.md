# Kindle 万年历（原生全屏显示）

把 Kindle 变成一页墨水屏万年历：农历、干支、节气、宜忌、整月日历，一屏说完。
不是浏览器网页——图片由服务端渲染成灰度 PNG，Kindle 端用 FBInk 直接写帧缓冲，开机自启，跨日自动换图。

## 组成

```
kindle-calendar/
├── render_calendar.py      # 渲染器：农历/节气/宜忌 → 任意分辨率灰度 PNG
├── requirements.txt
├── install_kindle.sh       # 把扩展拷进已挂载的 Kindle
├── kindle/extensions/calendar/   # KUAL 扩展（装进 Kindle）
│   ├── config.xml / menu.json
│   ├── bin/show.sh         # 全屏接管屏幕
│   ├── bin/fetch.sh        # 从服务端拉今日图
│   ├── bin/daemon.sh       # 常驻，跨日自动刷新
│   ├── bin/stop.sh         # 退出全屏
│   ├── bin/install_boot.sh # 开机自启
│   └── bin/screensaver.sh  # 可选：设为休眠屏保
└── docker/                 # 服务端：每 10 分钟出图 + HTTP 提供
```

## 一、先把 Kindle 越狱

你这台 `5.12.3` 属于 **KindleBreak** 支持区间（5.10.3 ~ 5.13.3）。

1. 打开飞行模式，确认 `设置 → 设备选项 → 设备信息 → 固件版本` 没变。
2. 下载 KindleBreak 包，解压到 Kindle 根目录。
3. 用体验版浏览器打开 `file:///mnt/us/kindlebreak.html`，等待自动重启。
4. 装 **hotfix**（重启后仍然保留越狱），装 **MRPI** 和 **KUAL**。
5. 装 **OTA 拦截**，或把可用空间压到 60~80MB，防止系统偷偷升级抹掉越狱。

> 官方流程会更新，以 KindleModding Wiki 的 5.10.3–5.13.3 页面为准。

## 二、出图：三种方式，任选其一

### 方式 A：GitHub Actions + jsDelivr（推荐，零服务器）

不需要 NAS、不需要公网 IP、不需要开机。GitHub 的免费 CI 每天定时跑一次渲染，把图推到 `assets` 分支，Kindle 通过 jsDelivr CDN 拉取，国内可直连。

1. 在 GitHub 新建一个 public 仓库，把本目录推上去（`.github/workflows/calendar.yml` 已包含）。
2. 仓库 `Settings → Actions → General` 里把 Workflow permissions 设为 **Read and write**。
3. 可选：在 `Settings → Secrets and variables → Actions → Variables` 新建 `CAL_W` / `CAL_H`（不填默认 1072×1448）。
4. 手动跑一次 workflow（Actions → render-calendar → Run workflow），约 1 分钟后 `assets` 分支会出现 `cal-YYYYMMDD.png` 和 `today.png`。
5. Kindle 端地址填：

```
https://cdn.jsdelivr.net/gh/<用户名>/<仓库名>@assets/cal-{date}.png
```

`{date}` 由设备端替换成当天日期（`20261206` 这种）。**每天一个独立文件名**，这样 CDN 缓存不会把旧图糊上来，也不用等 jsDelivr 刷新。

免费额度：public 仓库的 Actions 不计量，每天 1 次任务约 40 秒，一年也用不完；jsDelivr 每月 50GB 流量，一张图 40KB，一天拉 24 次也不到 30MB。

### 方式 B：GitHub Pages

同上，但把图发布到 `gh-pages` 分支并开启 Pages，地址变成：

```
https://<用户名>.github.io/<仓库名>/cal-{date}.png
```

Pages 的全球 CDN 在国内偶尔慢，但不需要第三方 CDN，依赖更少。

### 方式 C：自己已经有 Docker 主机（NAS / 群晖 / 软路由）

```bash
docker compose -f docker/docker-compose.yml up -d --build
curl -o today.png http://<主机IP>:8080/today.png
```

Kindle 填 `http://<主机IP>:8080/today.png`，适合只在局域网使用、又不想让日历上公网的情况。

### 为什么不直接用「万年历 API」

市面上（聚合数据、天行数据等）确实有农历/宜忌 API，但它们：返回 JSON 而不是图片、要注册 key、有免费额度与 QPS 限制、部分接口已停止维护。Kindle 上既没有 Pillow 也没有浏览器排版能力，拿到 JSON 还得自己渲染——反而更麻烦。所以「CI 出静态图 + CDN 分发」是最省事的组合。

### 完全离线的退路

如果你连公网都不想用：越狱后用 FBInk 在设备端直接画（`fbink -t` 写字、`fbink -k/-r` 画线框），农历数据用一份预生成的 `lunar.csv` 随包带进去。代价是排版自由度大幅下降，做不出上面这种版式，适合只想要「大字日期 + 农历」的极简版。

## 三、装进 Kindle

```bash
./install_kindle.sh /Volumes/Kindle
```

然后修改 `Kindle/extensions/calendar/etc/config`：

```
CAL_URL="https://cdn.jsdelivr.net/gh/<用户名>/<仓库名>@assets/cal-{date}.png"
CAL_W=1072
CAL_H=1448
```

在 Kindle 上依次操作：

1. **KUAL → 万年历 → 刷新图片**（拉今日图，约 1~3 秒）
2. **KUAL → 万年历 → 显示今日万年历**（停掉系统 UI，全屏显示）
3. 需要长期挂墙上：**设为开机自启**；只想休眠时看到：**设为休眠屏保**

## 四、退出与还原

- 退出全屏：**KUAL → 万年历 → 退出全屏**（脚本 `stop.sh`，会 `start lab126_gui` 恢复书库）
- 如果全屏时无法调出 KUAL：长按电源 20 秒强制重启，系统会正常启动
- 还原屏保：**KUAL → 万年历 → 还原休眠屏保**
- 彻底卸载：删除 `extensions/calendar` 与 `/etc/upstart/calendar.conf`

## 五、已知限制

- 全屏模式会停掉 `lab126_gui`，此时**不能读书**，定位是“常亮看板”或“休眠屏保”，不是阅读模式。
- 老机型无 RTC 备份电容，断电后首次联网前日期可能不准，脚本以联网校时后为准。
- 服务端不可达时保留上一张图，不会白屏。
- `eips` 只支持整屏刷新；想减少闪烁需依赖 FBInk 的局部刷新。
- 宜忌数据来自 `cnlunar`（协纪辨方书体系），仅供参考。

## 六、自定义

- 换字体：`CAL_FONT=/path/to/YourSerif.ttc python3 render_calendar.py`
- 换页脚：`--note "书房 · 自动刷新"`
- 换日期：`--date 2027-01-01`
- 改配色只需调 `render_calendar.py` 顶部 `BLACK/INK/GRAY/LIGHT/HAIR` 五个灰度值。