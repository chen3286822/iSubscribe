# Contributing to iSubscribe / 参与贡献

感谢你对 **iSubscribe** 的关注与贡献！在提交代码（Pull Request）或补丁前，请先阅读以下开发规范与**贡献者许可声明（CLA）**。

---

## 贡献者许可与双协议声明 (Contributor License Agreement & Dual Licensing)

1. **开源协议（AGPL-3.0）**：本公开仓库以 [GNU Affero General Public License v3.0 (AGPL-3.0)](LICENSE) 发布。
2. **商业双许可授权**：项目版权所有者（`chen3286822`）保留将本仓库代码（包括与私有商业模块组合后的发行版）以**商业/专有协议**进行独立分发（例如上架 Apple App Store 的官方版本或提供增值服务）的权利。
3. **提交贡献即视为同意（Inbound = Outbound + Dual-License Grant）**：
   当你向本仓库提交任何代码、文档或资源修改（包括但不限于 Pull Request、Patch 或 Issue 中的代码片段）时，即表示你确认：
   - 你是该贡献的原始作者，或拥有充分合法权利提交该贡献；
   - 你授予项目维护者（`chen3286822`）及项目后续授权继承人一项**永久、全球性、非独占、免版税、不可撤销的许可**，允许维护者同时在 **AGPL-3.0** 与**商业/专有双许可条款（含官方 App Store 发行版）**下使用、修改、再分发和再许可你的贡献。
4. **商标保留**：`iSubscribe` 名称、应用图标与品牌标识的商标权归项目维护者所有，开源代码许可不授予他人将上述品牌标识用于衍生分发或第三方商店上架的权利。

---

## English Summary

Thank you for contributing to **iSubscribe**!

1. **Open-Source License**: This public repository is licensed under the [GNU Affero General Public License v3.0 (AGPL-3.0)](LICENSE).
2. **Dual Licensing**: The project copyright holder (`chen3286822`) retains the right to distribute the codebase—alone or combined with private commercial modules—under separate commercial/proprietary terms (including official Apple App Store releases).
3. **Contributor License Grant**: By submitting a Pull Request, patch, or other contribution to this repository, you confirm that you have the legal right to submit it, and you grant the project maintainer (`chen3286822`) a perpetual, worldwide, non-exclusive, royalty-free, irrevocable license to use, modify, sublicense, and distribute your contribution under both **AGPL-3.0** and commercial/proprietary terms.
4. **Trademarks**: All rights to the `iSubscribe` name, logo, and brand assets are reserved by the maintainer.

---

## 开发规范 / Development Guidelines

- 请遵循 [AGENTS.md](AGENTS.md) 中的架构约束、纯 Dart 领域层分离要求与约定式提交规范（`feat:`、`fix:`、`docs:`、`refactor:`、`test:`、`chore:`）。
- 提交前请确保以下检查全部通过：
  - `server/`: `go test -v -race ./...`
  - `app/`: `flutter gen-l10n && flutter analyze && flutter test`
- 若你的 PR 主要针对服务商订阅价格或新服务预设模板，请优先提交至独立模板仓库 [`iSubscribe-Presets`](https://github.com/chen3286822/iSubscribe-Presets)。
