# Git ワークフロー

## コミットメッセージ形式

```
<type>(<scope>): <description>   # scope は任意
```

タイプ: feat, fix, refactor, docs, test, chore, perf, ci, build, style

プロジェクトに commitlint 設定がある場合はそちらを優先する。

## コミットルール

- 1 コミット 1 論理変更（複数の機能・修正を混ぜない）
- 大きな変更は機能単位・変更種別で分割してコミット
- コミットメッセージの言語はプロジェクトの既存コミット履歴に合わせる

## プッシュ・PR ルール

- 新規ブランチの場合は `-u` フラグ付きでプッシュ
- デフォルトブランチに直接コミット・プッシュしない
- PR 作成時は全コミット履歴を分析し、包括的なサマリーを作成

## 機能実装の進め方

- **新規開発・追加開発**：superpowers の流れに乗る（brainstorming から始め、writing-plans、test-driven-development、executing-plans / subagent-driven-development、requesting-code-review、verification-before-completion、finishing-a-development-branch などを状況に応じて使う）。
- **バグ修正**：規模にかかわらず TDD で進める。systematic-debugging で原因を特定し、まずバグを再現する失敗するテストを書いてから直す。改修が大きくなる場合は、設計と計画も行う。
- **テストの対象がない変更**（設定ファイルやドキュメントだけの変更、dotfiles など）：設計や計画は省いてよい。動作確認の手順を示す。
- コミットするときは `/commit` で論理単位に分ける。push と PR まで一気に行うときは `/commit-push-pr`。
