# Littoral 4.0

Minecraft Java 光影，包含大气、云体积、水面与反射。

A Minecraft Java shader pack with volumetric clouds, water and reflections.

[发行包](https://github.com/WYJ0904/littoral/releases/tag/v4.0-oss.1) · [源码](https://github.com/WYJ0904/littoral) · [官网](https://www.thewyj.uk)

## 安装

将 `Littoral-4.0.zip` 原样放入实例的 `shaderpacks`，在 Iris 中选择。重打包时保持 `shaders/` 位于压缩包根目录。见[渲染实现与边界](TECHNICAL.md)。

## 构建与验证

参考环境为 Minecraft Java 26.4.1、Fabric Loader 0.20.1、Iris 1.12.5 和 Sodium 0.9.4。用独立新世界检查编译日志、昼夜、水面与维度切换。

无需编译，源码已含体积数据。可安装 NumPy 后用 `py build_cloud.py .` 重建。`py verify.py` 离线复核 32 段历史计时记录。将正式 ZIP 放在仓库根目录后再次执行，可逐项核对包内源码。可选图像分析脚本见 [analysis](evidence/analysis/README.md)，需要 NumPy、Pillow 和自行采集的画面。

## 许可与维护

Original software by WYJ0904 — [https://www.thewyj.uk](https://www.thewyj.uk)

原创软件采用 [AGPL-3.0-only](LICENSE)，保留 [NOTICE](NOTICE) 中的署名与来源声明。历史 MIT 授权仍然有效。详见[署名示例](ATTRIBUTION.md)、[素材许可](ASSETS.md)及[第三方致谢](THIRD_PARTY_NOTICES.md)。

[贡献指南](CONTRIBUTING.md) · [私下报告安全问题](SECURITY.md)
