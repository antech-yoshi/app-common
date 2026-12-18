# app-common（自作の Mac アプリの共通部品）

自作のメニューバーアプリに共通の、次の2つの仕組みと、そのためのスクリプトです。

- **アップデート**：GitHub の Release に上げた新しい版を、アプリが自分で見つけて入れ替える
- **設定の同期**：アプリの設定を、iCloud Drive に置いたファイルで、ほかの Mac と同じにする。ファイルへの書き出し・読み込みもできる

各アプリのリポジトリには、ここのファイルを**写して**入れます（`Sources/AppCommon/` と `scripts/` の一部）。アプリを取ってきた人は、このリポジトリ無しで組み立てられます。直すときは、ここを直してから `scripts/copy-to.sh` で各アプリへ写します。

## 使っているアプリ

| アプリ | リポジトリ | 同期する設定 | 同期しない設定（Mac ごと） |
| --- | --- | --- | --- |
| InputHub | `inputhub` | ルール・キーの入れ替え・ウィンドウの移動・デバイスの別名 | 置き換えを有効にする・ログイン時に起動する |
| まっくら | `makkura` | マウスを動かしたら元に戻す | ログイン時に開く |
| おとわけ | `otowake` | アプリごとの音量と消音 | ログイン時に開く |
| Mission Control Extras | `mission-control-extras` | ショートカットごとのオン/オフ・ウインドウの下にアプリのアイコンを表示 | ログイン時に開く・メニュー項目を非表示 |
| Utsushi | `utsushi` | （アップデートだけ使う。設定の同期は Utsushi 自身の仕組み） | — |

Utsushi は、ほかのアプリと少し違います。

- 設定の同期は、ここの `SettingsSync` ではなく、Utsushi 自身の仕組み（iCloud Drive の `Utsushi/settings.json`）を使う。メニューに足すのは「アップデートを確認…」だけ
- XcodeGen と xcodebuild で組み立てる。ここの部品は `project.yml` の静的ライブラリの target（`AppCommon`、`Sources/AppCommon`）にして、アプリから `import AppCommon` する
- 版の番号などは `app_stamp_info` で書き換えず、`scripts/app-version.sh` の値を xcodebuild に渡して Info.plist に入れる（組み立てたあとに書き換えると、署名し直しが要るため）

どこでもワーク（`docodemowork`）の Mac 版は、先に作った別の仕組み（トークンにも対応）で更新しています。ここの部品は使っていません。

## 中身

| ファイル | すること |
| --- | --- |
| `Sources/AppCommon/AppCommon.swift` | アプリの名前など（`AppIdentity`）、`AppCommon.configure`、記録、試すときの引数（DEBUG のときだけ） |
| `Sources/AppCommon/ReleaseFeed.swift` | GitHub の Release の一覧から、新しい版を選ぶ |
| `Sources/AppCommon/Updater.swift` | 確かめる時機（起動して 8 秒後・1日1回・メニュー）、取ってくる、知らせる |
| `Sources/AppCommon/UpdateInstaller.swift` | 取ってきた版を確かめて入れ替え、起動し直す |
| `Sources/AppCommon/UpdatePanel.swift` | 画面の右上に出す知らせ |
| `Sources/AppCommon/SyncDocument.swift` | 同期するファイルの形と、どちらの設定を使うかの判断（`SyncPlanner`） |
| `Sources/AppCommon/SettingsSync.swift` | iCloud Drive のファイルとの同期、書き出し・読み込み、バックアップ |
| `Sources/AppCommon/AppCommonMenus.swift` | メニューの項目（NSMenu 用の `AppCommonMenu`、SwiftUI 用の `AppCommonMenuContent`） |
| `scripts/app-version.sh` | 組み立てるときに、版の番号（コミットの日時）・コミット・更新を探しに行くリポジトリを Info.plist に入れる |
| `scripts/release.sh` | いまのコミットから組み立てて、GitHub の Release を作る（`DRY_RUN=1` なら Release を作らずに、組み立て・確かめ・zip・説明づくりまでを試す） |
| `scripts/install-release.sh` | Release の zip を確かめてから `/Applications` に入れる（新しい Mac に入れるとき） |
| `scripts/copy-to.sh` | 上のファイルを、アプリのリポジトリへ写す |

## アプリに入れるとき

1. アプリのリポジトリに `scripts/app.env` を作る（`release.sh`・`install-release.sh` が読む）

   ```bash
   APP_DISPLAY="まっくら"              # 人に見せる名前
   APP_BUNDLE="Makkura.app"            # 組み立てたアプリの名前
   BUNDLE_ID="technology.ansung.Makkura"
   EXECUTABLE="Makkura"                # Contents/MacOS の中の名前
   ASSET="Makkura.zip"                 # Release に付ける zip の名前
   SUPPORT_FOLDER="Makkura"            # ~/Library/Application Support の中のフォルダー
   BUILD_COMMAND="./scripts/build-app.sh"
   APP_BUILD_DIR="build"               # 組み立てたアプリができるフォルダー
   ```

2. `./scripts/copy-to.sh ../makkura` で写す
3. 組み立てに入れる
   - SwiftPM のアプリ：`Package.swift` に `.target(name: "AppCommon")` を足し、アプリの target の `dependencies` に `"AppCommon"` を足す（`import AppCommon`）
   - `swiftc` で組み立てるアプリ：`Sources/AppCommon/*.swift` も一緒にコンパイルする（同じモジュールになるので `import` は要らない）
4. 組み立てるスクリプトで、`source scripts/app-version.sh` のあと、Info.plist を写したところで `app_stamp_info <Info.plist>` を呼ぶ。開発用の証明書（Apple Development など）で署名する（その場かぎりの署名だと、アプリの中から更新できない）
5. アプリの起動のときに呼ぶ

   ```swift
   AppCommon.configure(
       AppIdentity(displayName: "まっくら", appBundleName: "Makkura.app", assetName: "Makkura.zip",
                   supportFolderName: "Makkura", settingsName: "Makkura"),
       log: Log.write            // アプリの記録にも書くとき（省けば、システムのログだけ）
   )
   let sync = SettingsSync(
       snapshot: { /* ほかの Mac でも使える設定を JSON のオブジェクトにする */ },
       apply: { data in /* 受け取った設定を入れる。この版で読めない設定なら NewerSettingsError を投げる */ },
       isPristine: { /* まだ何も設定していないか */ }
   )
   sync.start()                  // 設定を変えたら sync.localDidChange() を呼ぶ
   Updater.shared.start()
   ```

6. メニューに足す：`AppCommonMenu.syncItem()`（「設定の同期」）と `AppCommonMenu.updateItem()`（「アップデートを確認…」）。SwiftUI のメニューなら `Menu { AppCommonMenuContent() }`

## アップデートのしくみ

- 新しい版は、アプリのリポジトリの GitHub の Release（タグ `mac-<版の番号>`、zip `<ASSET>`）。リポジトリは公開なので、トークンは使わない。リポジトリが見つからない（404）ときは、非公開になっていないかを知らせる
- 版の番号は、もとにしたコミットの日時（UTC、`yyyyMMdd.HHmmss`）。組み立てるときに CFBundleVersion に入れる。同じコミットから組み立てれば、どの Mac でも同じ番号になる
- 起動して 8 秒後と、1日1回（1時間ごとに、前に確かめてから1日たったかを見る）、メニューの「アップデートを確認…」で確かめる。自分から確かめるのは止められる
- 入れ替える前に確かめること：zip の中身がアプリだけ・バンドル ID が同じ・版の番号がタグと同じで、いまより新しい・署名がいま動いているアプリの要件（同じ証明書・同じバンドル ID）を満たす
- 入れ替えは `renamex_np(RENAME_SWAP)` で一度に行い、前の版は `~/Library/Application Support/<SUPPORT_FOLDER>/<名前>-previous.zip` に1つだけ残す。アプリを `NSApp.terminate` で終わらせてから（後始末をしてから）起動し直し、「更新しました」と知らせる
- 同じ証明書で署名した版なので、アクセシビリティなどの許可は外れない

## 設定の同期のしくみ

- ファイル：iCloud Drive の `Mac アプリの設定/<settingsName>.json`

  ```json
  {
    "app" : "Makkura",
    "format" : 1,
    "savedAt" : "2026-12-15T05:12:00.123Z",
    "savedBy" : "Mac mini",
    "settingsVersion" : 1,
    "settings" : { "restoreOnMouse" : false }
  }
  ```

- 変わったことに気づく：ファイルの変化の知らせ（`NSFilePresenter`）、60 秒ごとの見回り（iCloud が知らせなしで入れ替えたとき）、スリープから戻ったとき
- どちらを使うか（`SyncPlanner`）。「合わせた設定」は、この Mac が最後に iCloud と同じにしたときの設定

  | iCloud | この Mac | すること |
  | --- | --- | --- |
  | 無い | まだ何も設定していない | 書かずに待つ（ほかの Mac の設定が届けば入れる。この Mac で変えたら書く） |
  | 無い | 設定してある | この Mac の設定を書く |
  | この Mac と同じ | — | 何もしない |
  | 違う（初めて同期する） | まだ何も設定していない | iCloud の設定を入れる |
  | 違う（初めて同期する） | 設定してある | どちらを使うかを聞く |
  | 変わった | 変えていない | iCloud の設定を入れる |
  | 変わっていない | 変えた | この Mac の設定を書く |
  | 変わった | 変えた | あとで変えたほうを使う |

- この Mac の設定を上書きする前に `~/Library/Application Support/<SUPPORT_FOLDER>/設定のバックアップ/` に残す（新しいものから 10 個）。「設定を読み込む…」で戻せる
- 壊れたファイルは消さずに「（読めなかったもの …）」と名前を変えてよけ、この Mac の設定を書き直す（この Mac がまだ何も設定していなければ、書かずに待つ）
- 新しい Mac で、iCloud のファイルが届く前にアプリを起動しても、初めのままの設定は書かない（書くと、ほかの Mac がそれを入れて設定が消えるため）。メニューには「iCloud にまだ設定がありません」と出て、ファイルが届けば聞かずに入れる
- 古い版のアプリが、新しい版の設定を消さないように：
  - `format`（ファイルの形）や `settingsVersion`（アプリの設定の形。アプリが決める）が、知っているより新しければ、読まず、上書きもしない
  - アプリが入れられなかった設定（`apply` が失敗した。`NewerSettingsError` もここ）は、iCloud のファイルが変わるまで上書きしない。同期をいったん外して付け直すと、どちらを使うかを聞き直す
  - 古い版では読み落とす形にアプリの設定を変えたら、そのアプリの `settingsVersion` を上げる
- 同期をオフにすると、合わせた設定を忘れる（もう一度オンにしたら、初めてのときと同じに扱う）
- 初めて iCloud Drive のファイルを使うとき、macOS が「iCloud Drive のファイルにアクセスしようとしています」と聞いてくる（アプリごと・Mac ごとに1回）

## 確かめ方

```bash
swift test
```

版の番号の比べ方、Release の選び方、zip の中身の確かめ方、同期の判断、ファイルの形を確かめます（14 件）。

DEBUG で組み立てたアプリは、次の引数で、模擬の GitHub や試しの同期フォルダーを相手に動かせます（`AppCommon.swift` の `AppCommonTestHooks`）。

| 引数 | すること |
| --- | --- |
| `-testUpdateAPI <URL>`・`-testUpdateRepository <owner/name>` | 更新を探しに行く先を変える |
| `-testUpdateScript check\|install` | 起動したら確かめる（`install` なら入れ替えまで進める） |
| `-testSyncFolder <フォルダー>` | iCloud Drive の代わりに使うフォルダー（このときは、問いや知らせを画面に出さず、記録に残す） |
| `-testSyncChoice useRemote\|useLocal\|off` | 初めて同期するときの問いへの答え |
| `-testSyncPoll <秒>` | 見回りの間隔 |
| `-testLog <ファイル>` | 記録をこのファイルにも書く |

2026-12-15 に、試しのアプリと模擬の GitHub・試しのフォルダーで次を確かめました。

- 更新：古い版が新しい Release を見つけ、取ってきて（トークン無し・リダイレクトあり）確かめ、入れ替えて起動し直す。起動し直した版が「更新しました」と知らせ、引数を引き継ぎ、前の版を zip で残す
- 同期：2つのアプリの間で、どちらで変えても伝わる・知らせなしで入れ替わったファイルに見回りで気づく・壊れたファイルをよける・新しい形のファイルに触れない・書き出しと読み込み・初めての同期で「この Mac の設定を使う」「iCloud の設定を使う」（バックアップを残す）・同期のオフとオン・`settingsVersion` が新しいファイルや入れられない設定を上書きしない・新しい版で書き出した設定の読み込みを断る・iCloud にファイルが無いときに初めのままで起動しても書かずに待ち、あとから届いた設定を聞かずに入れる（この場面は、最初の Release のあとで見つけて直したときに足した）
- `install-release.sh`：入れる・入れ直す（前の版を残す）・余計なものが入った zip やその場かぎりの署名の zip を断る・署名の違うアプリは `FORCE=1` のときだけ入れ替える
- 4つのアプリで `DRY_RUN=1 ./scripts/release.sh` を通し、できた zip を `install-release.sh` で試しのフォルダーに入れられること（名前に空白のある Mission Control Extras も）
