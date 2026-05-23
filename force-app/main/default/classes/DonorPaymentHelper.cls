public without sharing class DonorPaymentHelper {

    public static void processEvents(List<Donor_Payment__e> events) {
        List<Opportunity> oppsToUpdate = new List<Opportunity>();
        List<Receipt_For_NGO__c> receiptsToInsert = new List<Receipt_For_NGO__c>();

        for (Donor_Payment__e event : events) {
            // 1. Find Opportunity by Razorpay short_url first, fallback to reference_id
            List<Opportunity> oppList = new List<Opportunity>();

            if (String.isNotBlank(event.Short_Url__c)) {
                oppList = [
                    SELECT Id, Name, Amount, Payment_Status__c, Razorpay_Ref__c
                    FROM Opportunity
                    WHERE Razorpay_Ref__c = :event.Short_Url__c
                    LIMIT 1
                ];
            }

            // Fallback: match by Opportunity Id if short_url didn't match
            if (oppList.isEmpty() && String.isNotBlank(event.Reference_Id__c)) {
                oppList = [
                    SELECT Id, Name, Amount, Payment_Status__c, Razorpay_Ref__c
                    FROM Opportunity
                    WHERE Id = :event.Reference_Id__c
                    LIMIT 1
                ];
            }

            // 2. If Opp found and not already marked Success, update it
            if (!oppList.isEmpty() && oppList[0].Payment_Status__c!= 'Success') {
                Opportunity opp = oppList[0];
                opp.Payment_Status__c = 'Success';
                opp.StageName = 'Closed Won';
                opp.Probability = 100;
                oppsToUpdate.add(opp);

                // 3. Map Razorpay payment method to your picklist values
                String method = event.Payment_Method__c;
                String mappedMethod;

                if (method == 'upi') {
                    mappedMethod = 'UPI';
                } else if (method == 'netbanking') {
                    mappedMethod = 'Net Banking';
                } else if (method == 'card') {
                    mappedMethod = 'Credit Card';
                } else if (method == 'debit_card') {
                    mappedMethod = 'Debit Card';
                } else {
                    mappedMethod = 'Other';
                }

                // 4. Create Receipt record
                Receipt_For_NGO__c receipt = new Receipt_For_NGO__c();
                receipt.Opportunity__c = opp.Id;
                receipt.Amount_Paid__c = opp.Amount;
                receipt.Payment_Method__c = mappedMethod;
                receipt.Payment_Date__c = event.Payment_Date__c;
                receipt.Payment_ID__c = event.Payment_ID__c;
                receiptsToInsert.add(receipt);
            }
        }

        // Bulk DML outside loop
        if (!oppsToUpdate.isEmpty()) {
            update oppsToUpdate;
        }
        if (!receiptsToInsert.isEmpty()) {
            insert receiptsToInsert;
        }
    }
}