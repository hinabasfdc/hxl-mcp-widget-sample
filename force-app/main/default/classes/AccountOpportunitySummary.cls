global without sharing class AccountOpportunitySummary {

    @InvocableMethod(label='取引先の商談サマリーを取得' description='取引先名から、商談件数・フェーズ別件数・未クローズ商談の合計金額を取得します。')
    global static List<SummaryResponse> getAccountOpportunitySummary(List<SummaryRequest> requests) {
        List<SummaryResponse> responses = new List<SummaryResponse>();

        for (SummaryRequest req : requests) {
            SummaryResponse res = new SummaryResponse();
            res.summary = buildSummary(req.accountName);
            responses.add(res);
        }

        return responses;
    }

    private static Summary buildSummary(String accountName) {
        Summary summary = new Summary();
        summary.accountName = accountName;
        summary.accountInitials = toInitials(accountName);
        summary.totalOpportunityCount = 0;
        summary.stageSummaryText = '';
        summary.openOpportunityAmount = 0;

        List<Account> accounts = [
            SELECT Id, Name
            FROM Account
            WHERE Name LIKE :('%' + accountName + '%')
            ORDER BY Name
            LIMIT 1
        ];

        if (accounts.isEmpty()) {
            return summary;
        }

        Account acc = accounts[0];
        summary.accountName = acc.Name;
        summary.accountInitials = toInitials(acc.Name);

        List<String> stageSummaryParts = new List<String>();
        for (AggregateResult ar : [
            SELECT StageName, COUNT(Id) opportunityCount
            FROM Opportunity
            WHERE AccountId = :acc.Id
            GROUP BY StageName
            ORDER BY StageName
        ]) {
            String stageName = (String) ar.get('StageName');
            Integer count = (Integer) ar.get('opportunityCount');

            summary.totalOpportunityCount += count;
            stageSummaryParts.add(stageName + ': ' + count + '件');
        }
        summary.stageSummaryText = String.join(stageSummaryParts, ' / ');

        AggregateResult openTotal = [
            SELECT SUM(Amount) totalAmount
            FROM Opportunity
            WHERE AccountId = :acc.Id AND IsClosed = false
        ];
        Decimal openAmount = (Decimal) openTotal.get('totalAmount');
        summary.openOpportunityAmount = (openAmount != null) ? openAmount : 0;

        summary.totalOpportunityCountText = summary.totalOpportunityCount + '件';
        summary.openOpportunityAmountFormatted = formatCurrency(summary.openOpportunityAmount);

        return summary;
    }

    // ウィジェット表示用に3桁区切りの「¥」表記へ整形する(Decimal.format()はロケール依存のため使わない)
    private static String formatCurrency(Decimal amount) {
        Long rounded = amount.round();
        String sign = (rounded < 0) ? '-' : '';
        String digits = String.valueOf(Math.abs(rounded));

        List<String> groups = new List<String>();
        Integer len = digits.length();
        Integer head = Math.mod(len, 3);
        if (head > 0) {
            groups.add(digits.substring(0, head));
        }
        for (Integer i = head; i < len; i += 3) {
            groups.add(digits.substring(i, i + 3));
        }

        return sign + '¥' + String.join(groups, ',');
    }

    // アバター表示用に、法人格の接頭辞を除いた先頭1文字を取り出す
    private static String toInitials(String name) {
        if (String.isBlank(name)) {
            return '?';
        }
        String bareName = name.replace('株式会社', '').replace('有限会社', '').trim();
        return String.isBlank(bareName) ? name.substring(0, 1) : bareName.substring(0, 1);
    }

    global class SummaryRequest {
        @InvocableVariable(label='取引先名' description='検索対象の取引先名(部分一致)' required=true)
        public String accountName;
    }

    global class SummaryResponse {
        @InvocableVariable(label='商談サマリー')
        public Summary summary;
    }

    global class Summary {
        @InvocableVariable public String accountName;
        @InvocableVariable public String accountInitials;
        @InvocableVariable public Integer totalOpportunityCount;
        @InvocableVariable public String stageSummaryText;
        @InvocableVariable public Decimal openOpportunityAmount;
        @InvocableVariable public String totalOpportunityCountText;
        @InvocableVariable public String openOpportunityAmountFormatted;
    }
}
