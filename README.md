# NativeProbe

ネイティブ開発の全フロー（コード → CIビルド → 署名 → 実機実行）を一度通すための体験用アプリです。本命アプリではありません。

- SwiftUI / Swift 5 / iOS 17.0以上 / iPad専用
- Bundle ID: `com.takishita.nativeprobe`
- 外部依存なし（Apple標準フレームワークのみ）

## アプリの中身（タブ式）

| タブ | 内容 | 使っているもの |
|---|---|---|
| デバイス | モデル・機種ID・OS・バッテリー残量/状態・ストレージ・画面 | UIKit (UIDevice) |
| お絵描き | キャンバス、ペン/消しゴム切替、クリア、ストローク数表示 | PencilKit |
| センサー | 加速度・ジャイロのライブ値（約10Hz） | CoreMotion |
| 音声認識 | 日本語（ja-JP）の音声認識、権限フロー付き、ライブ文字起こし | Speech / AVFoundation |
| 写真OCR | 写真を選んで文字認識（日本語＋英語）して表示 | PhotosUI / Vision |
| テスト | ハプティクス各種、ローカル通知（許可リクエスト＋5秒後テスト通知） | UIKit / UserNotifications |

## 全体の流れ

```
Muse がコードを書く（このリポジトリ）
  → GitHub に push
  → GitHub Actions (macOS) が署名なし IPA をビルド
  → IPA をダウンロード
  → Windows の Sideloadly で無料 Apple ID で署名して iPad mini にインストール
  → （任意）以後は SideStore で iPad 単体で更新
```

Mac は不要です。ビルドは GitHub Actions の macOS ランナーが担います。

## 手順

### 1. GitHub に空リポジトリを作る（ユーザー作業）

Muse 側からはリポジトリを作成できないため、ここだけ先にやってください。

- public 推奨（macOS ランナーが無料・無制限枠で使えます。private でも体験数回分は無料枠内です）
- リポジトリ名は任意（例: `native-probe`）

### 2. このプロジェクトを push する

```bash
git init
git add .
git commit -m "NativeProbe v1"
git branch -M main
git remote add origin https://github.com/<あなたのアカウント>/native-probe.git
git push -u origin main
```

（Muse 経由で進める場合は、リポジトリの URL を Muse に渡せば push 以降を任せられます）

### 3. GitHub Actions でビルドする

- push すると自動で `Build IPA` ワークフローが走ります。手動実行も可: リポジトリの **Actions** タブ → `Build IPA` → **Run workflow**
- 完了したら、その実行ページ下部の **Artifacts** から `NativeProbe-ipa` をダウンロードし、zip を展開して `NativeProbe.ipa` を取り出します
- ビルドが失敗したら、Actions のログを Muse に見せてください。ログを読んで修正し、再 push します（この往復も体験のうちです）

### 4. Sideloadly でインストールする（Windows、ユーザー作業）

事前に iPad mini 側で:

- **開発者モードを ON**: 設定 → プライバシーとセキュリティ → 開発者モード
- 初回は USB ケーブルで PC と接続します

手順:

1. Windows に Sideloadly をインストールして起動
2. iPad を USB 接続し、iPad 側で「このコンピュータを信頼」を許可
3. Sideloadly に自分の **Apple ID**（無料のもので可）を入力
4. `NativeProbe.ipa` をドラッグ＆ドロップして **Start**
5. インストール後、iPad の 設定 → 一般 → VPNとデバイス管理 で、自分の Apple ID のプロファイルを**信頼**
6. ホーム画面から NativeProbe を起動

注意（無料 Apple ID の制限）:

- 署名は **7日で失効**します。期限が切れたら Sideloadly で再インストール（再署名）が必要です
- 同時にサイドロードできるアプリは **3つまで**、App ID は週10個までです
- Apple Developer Program（有料）への加入は不要です

### 5.（任意）SideStore を入れる

初回セットアップ後は、SideStore を使うと PC なしで iPad 単体で署名の更新や再インストールができます。7日更新の手間を減らしたい場合に検討してください。

## ユーザーにしかできないこと（チェックリスト）

- [ ] GitHub に空リポジトリを作成する
- [ ] GitHub アカウントで push / Actions の実行を確認する
- [ ] iPad で開発者モードを ON にする
- [ ] iPad を PC に USB 接続し、「信頼」を許可する
- [ ] Sideloadly に自分の Apple ID でサインインする（パスワードを Muse に渡す必要はありません）
- [ ] iPad の設定で開発者プロファイルを「信頼」する
- [ ] アプリ初回起動時に、マイク / 音声認識 / 写真 / 通知の許可ダイアログに応答する

## ローカル構成

```
NativeProbe/
├─ NativeProbe.xcodeproj/     Xcode プロジェクト（署名は無効設定、CIが上書き）
├─ NativeProbe/
│  ├─ NativeProbeApp.swift    エントリポイント
│  ├─ ContentView.swift       TabView
│  ├─ DeviceTab.swift         デバイス情報
│  ├─ DrawTab.swift           PencilKit
│  ├─ MotionTab.swift         CoreMotion
│  ├─ SpeechTab.swift         Speech 音声認識
│  ├─ OCRTab.swift            PhotosUI + Vision OCR
│  ├─ TestTab.swift           ハプティクス + ローカル通知
│  ├─ Info.plist              権限の説明文言（マイク/音声認識/フォトライブラリ）
│  └─ Assets.xcassets/        アプリアイコン
└─ .github/workflows/build-ipa.yml
```
