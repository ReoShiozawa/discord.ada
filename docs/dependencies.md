# 依存関係とライセンス

[English](dependencies.en.md)

Discord_Ada本体はMIT Licenseです。依存componentはそれぞれのlicenseに従います。
正確なversionは`alire/alire.lock`を正としてください。

| Component | 用途 | License確認先 |
|---|---|---|
| AWS | HTTP、WebSocket、TLS integration | upstream package/repository |
| GNATCOLL | JSON backend | upstream package/repository |
| AUnit | test framework | upstream package/repository |
| OpenSSL | TLS backend | installed package/upstream |
| GNAT / Ada runtime | compiler/runtime | selected toolchain |

repositoryはこれらの著作権やlicenseを置き換えません。binaryを再配布する場合は、
linkされたcomponentのlicense、notice、source提供条件を配布者が確認してください。

依存versionを変更するpull requestでは、`alire.toml`と`alire/alire.lock`を
同時に更新し、license変更の有無を記載してください。
