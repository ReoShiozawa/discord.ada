# 依存関係とライセンス

[English](dependencies.en.md)

Discord_Ada本体はMIT Licenseです。依存componentはそれぞれのlicenseに従います。
互換version範囲は`alire.toml`を正とし、正確なversionは各platformでAlireが
解決します。生成される`alire/alire.lock`はplatform依存のため追跡しません。

| Component | 用途 | License確認先 |
|---|---|---|
| AWS | HTTP、WebSocket、TLS integration | upstream package/repository |
| GNATCOLL | JSON backend | upstream package/repository |
| AUnit | test framework | upstream package/repository |
| OpenSSL | TLS backend | installed package/upstream |
| GNAT / Ada runtime | compiler/runtime | selected toolchain |

repositoryはこれらの著作権やlicenseを置き換えません。binaryを再配布する場合は、
linkされたcomponentのlicense、notice、source提供条件を配布者が確認してください。

依存versionを変更するpull requestでは、`alire.toml`を更新し、解決結果を
buildとtestで検証して、license変更の有無を記載してください。
