# Changelog

本项目遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 和
[Semantic Versioning](https://semver.org/lang/zh-CN/)。

## [Unreleased]

### Added

- 线上部署链路：本地 `git push deploy main` → 服务器 bare 仓库 `post-receive` 钩子 → `scripts/deploy.sh`（构建镜像、替换容器、健康检查、失败回滚）
- README「线上主机」一节，说明更新与同步流程
- `scripts/publish.sh` 一键发布脚本（自动提交 → 同步 GitHub → 推服务器部署），README 补充用法

## [0.1.3] - 2026-11-07

### Fixed

- Release workflow 改为通过 GitHub API 读取 annotated tag 正文，不再依赖 runner 本地存在 tag 对象

## [0.1.2] - 2026-11-07

### Changed

- Release 说明改为「tag 注释 + 自动 changelog」合并
- Release 工作流增加版本校验与 prerelease 自动识别

### Added

- `CHANGELOG.md`
- README「发布」一节，补充发版流程

## [0.1.1] - 2026-11-07

### Added

- GitHub Actions CI：Node 18 / 20 / 22 冒烟测试 + Docker 构建
- tag 触发的 Release workflow
- `docs/PHILOSOPHY.md` 与 README「理念」一节
- 仓库 topics、CI 徽章

## [0.1.0] - 2026-11-07

### Added

- 首次开源发布
- 行情总览、历史研究、市场规模、个股分析四个页面
- 零依赖 Node 服务、手写 SVG 图表、Dockerfile、MIT License
