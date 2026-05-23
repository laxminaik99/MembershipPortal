public without sharing class DonorUpdateHelper {
    public static String updateDonorStatus(
        String shortUrl,
        String referenceId,
        String paymentMethod,
        String paymentId,
        DateTime paymentDate
    ) {
        try {
            Donor_Payment__e event = new Donor_Payment__e(
                Short_Url__c = shortUrl,
                Reference_Id__c = referenceId,
                Payment_Method__c = paymentMethod,
                Payment_ID__c = paymentId,
                Payment_Date__c = paymentDate
            );
            Database.SaveResult sr = EventBus.publish(event);
            if (sr.isSuccess()) {
                return '{"step":"SUCCESS","reason":"Event published"}';
            } else {
                return '{"step":"FAILED","reason":"' + sr.getErrors()[0].getMessage() + '"}';
            }
        } catch(Exception e) {
            return '{"step":"EXCEPTION","error":"' + e.getMessage() + '"}';
        }
    }
}