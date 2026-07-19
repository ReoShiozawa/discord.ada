# リリース手順

[English](releasing.en.md)

この文書はメンテナー向けです。現在の`0.1.0-dev`を最初の公開releaseへ進める
場合を含みます。

## 現在公開前に必要な外部情報

repositoryには推測した連絡先を保存していません。Alire Indexへ提出する前に、
メンテナー本人が次を確定してください。

- 公開repository URL
- 公開用の連絡可能なemail address
- Alire Indexを管理するGitHub login

`alire.toml`へ次を追加します。

```toml
maintainers = ["ReoShiozawa <contact-email>"]
maintainers-logins = ["github-login"]
website = "https://github.com/owner/repository"
```

Alireの`maintainers`はIndex登録時に有効なemailが必須です。仮addressや第三者の
addressを使わないでください。

## 1. Repository準備

- Git repositoryを初期化し、公開remoteを設定する
- default branch protectionとrequired CIを有効化する
- GitHub private vulnerability reportingを有効化する
- issueとpull requestを有効化する
- `LICENSE`、README、SECURITY、CONTRIBUTINGがdefault branchにあることを確認
- `.gitignore`対象の生成物や`.env`がtrackedでないことを確認

## 2. Version確定

release versionをSemantic Versioningで決めます。最初の候補は`0.1.0`です。

- `alire.toml`の`version`
- `src/discord.ads`の`Version`
- READMEとSECURITYのversion表記
- CHANGELOGの`Unreleased`をrelease日付きversionへ変更

`config/`はAlire生成物なので直接配布用の正本として編集しません。
`alr build`で再生成します。

## 3. License・依存関係

- `alire.toml`が`licenses = "MIT"`である
- `LICENSE`がMIT全文と`Copyright (c) 2026 ReoShiozawa`を含む
- dependency変更が`alire.toml`へ反映され、CIで解決・検証されている
- [依存関係とライセンス](dependencies.md)を確認する
- binaryを配布する場合はlink対象のlicense/notice条件を別途確認する

## 4. 品質確認

```sh
alr show
alr build --validation
alr exec -- gprbuild -P tests/discord_ada_tests.gpr
alr exec -- tests/bin/test_discord_ada
alr exec -- gprbuild -P examples/examples.gpr
alr exec -- examples/bin/gateway_transport_probe
```

可能ならLinuxとmacOSの両方で確認します。認証付きtestは専用application/guildで
実行し、production Tokenを使いません。

## 5. 秘密情報と配布内容

```sh
git status --short
git ls-files
git grep -nE 'DISCORD_BOT_TOKEN=.+|Authorization: Bot |Bot [A-Za-z0-9._-]{20,}'
```

- Token、PAT、private key、`.env`がない
- `obj/`、`lib/`、`config/`、test/example binaryがない
- test用文字列が実credentialではない
- archiveを展開して同じ確認を行う

## 6. Release commitとtag

1. release branchでversionとCHANGELOGを更新
2. CI成功後にdefault branchへmerge
3. signed annotated tag `vX.Y.Z`を作成
4. tagをpush
5. GitHub ReleaseへCHANGELOGの内容と既知の制約を掲載

source archiveはGitHubまたはAlireが生成するものを使用し、手作業で生成物を
混入させないでください。

## 7. Alire

cleanなGit checkoutと公開済みtag/commitから実行します。

```sh
alr publish
```

assistantが生成したmanifest、origin、hash、maintainer情報、build結果を確認して
からIndexへのpull requestを送信します。公開後は新規workspaceで次を確認します。

```sh
alr index --update-all
alr show discord_ada
alr with discord_ada
```

## 8. 公開後

- READMEのinstall説明をIndex公開済みに更新
- CHANGELOGへ次の`Unreleased` sectionを作成
- announcementで開発版/安定版の区別と既知の制約を明示
- security reportとissueを監視
- 重大な問題はrelease noteへ追記し、必要なら修正版を公開

## Rollback

公開済みtagを付け替えません。問題がある場合はGitHub Releaseへ警告を追記し、
修正版を新しいpatch versionとして公開します。漏えいしたTokenやkeyはreleaseを
削除するだけでなく発行元で失効させます。
