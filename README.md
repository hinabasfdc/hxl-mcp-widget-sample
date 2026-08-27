# HXL / MCP サンプル：取引先の商談サマリーウィジェット

ブログ記事「[Headless Experience Layer によるカスタムウィジェット：MCP 経由で取引先の商談サマリを AI エージェントアプリに表示する](https://developer.salesforce.com/jpblogs/2026/08/headless-experience-layer-custom-ui-widget-jp)」のサンプルソース一式です。

取引先名を渡すと、**商談数・フェーズ別商談数・未クローズ商談の合計金額**を、AI エージェントアプリ（ChatGPT / Claude など）にリッチなカードとして表示します。表示されるのは組織の実データです。

## 前提

- Salesforce 組織（検証には Developer Edition または Sandbox を推奨）
- 組織のインスタンスが **Summer '26 Patch 14.4 以降**であること
- 組織で **HXL（Headless Experience Layer）が有効化**されていること
- Salesforce CLI（`sf`）＆ VS Code + Salesforce & Agentforce の拡張機能
- API バージョン `67.0`

## 構成

```
force-app/main/default/
├─ classes/
│  └─ AccountOpportunitySummary.cls        … 商談サマリーを取得する Apex（データ取得）
├─ genAiFunctions/
│  └─ Get_Account_Opportunity_Summary/     … Agent Action（API カタログへの登録）
├─ lightningTypes/
│  ├─ accountOpportunitySummary/           … Apex 型のラッパー
│  ├─ accountOpportunitySummaryOutputValues/ … 中間エンベロープ
│  └─ accountOpportunitySummaryResult/     … 最上位エンベロープ + renderer（属性マッピング）
├─ uiWidgets/
│  └─ accountSummaryCard/                  … ウィジェットの UI（tile ツリー）
└─ mcpServerDefinitions/
   └─ accountopportunityserver…            … MCP サーバー定義（tools と resources を接続）
```

## デプロイ

```bash
sf project deploy start \
  --source-dir force-app/main/default \
  --target-org <your-org-alias> \
  --wait 15
```

デプロイ後、**設定（Setup）から MCP サーバーを手動で有効化**し、AI エージェントアプリ側でコネクタ（プラグイン）として接続してください。詳細はブログ記事本文を参照してください。

## 補足

- ウィジェットの表示を変更しても AI エージェントアプリ側に反映されない場合は、まずクライアント側で「ツールの更新」を試してみてください。
- それでも変更が反映されない場合は、`resourceUri` をキーにテンプレートをキャッシュしているようなので。LightningTypeBundle を新しい API 名（例：`…ResultV2`）にコピーし、`McpServerDefinition` の `<resourceUri>` / `<uiResource>` を更新して、コネクタを再登録してください（記事のコラム参照）。
