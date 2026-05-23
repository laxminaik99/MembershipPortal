public without sharing class paymentButtonfee {

    /**
     * Called by MembershipTrigger after insert.
     * Creates a Razorpay payment link and writes the short_url
     * back to Membership__c.Razorpay_Ref__c.
     *
     * Amount: ₹20,000 = 2,000,000 paise (Razorpay uses paise).
     * Custom Label "Membership_Payment_Amount" should store: 2000000
     */
    @future(callout=true)
    public static void createPaymentLink(Set<Id> memberIds) {

        List<Membership__c> updateList = new List<Membership__c>();

        Integer paymentAmount = 2000000; // default ₹20,000 in paise
        try {
            paymentAmount = Integer.valueOf(System.Label.Membership_Payment_Amount);
        } catch (Exception labelEx) {
            System.debug('Label missing, using default: ' + labelEx.getMessage());
        }

        for (Id memberId : memberIds) {
            HttpRequest req = new HttpRequest();
            req.setEndpoint('callout:Razorpay/v1/payment_links');
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');

            Map<String, Object> body = new Map<String, Object>{
                'amount'         => paymentAmount,
                'currency'       => 'INR',
                'accept_partial' => false,
                'description'    => 'Membership Payment',
                'reference_id'   => String.valueOf(memberId),
                'callback_url' => 'https://momentum-app-8719--developer.sandbox.my.site.com/TTPS',
    'callback_method' => 'get'
            };
            req.setBody(JSON.serialize(body));

            try {
                HttpResponse res = new Http().send(req);
                if (res.getStatusCode() == 200 || res.getStatusCode() == 201) {
                    Map<String, Object> responseMap =
                        (Map<String, Object>) JSON.deserializeUntyped(res.getBody());

                    String shortUrl = String.valueOf(responseMap.get('short_url'));
                    updateList.add(new Membership__c(
                        Id              = memberId,
                        Razorpay_Ref__c = shortUrl
                    ));
                } else {
                    System.debug('Razorpay error for ' + memberId
                        + ' | Status: ' + res.getStatusCode()
                        + ' | Body: '   + res.getBody());
                }
            } catch (Exception calloutEx) {
                System.debug('Callout failed for ' + memberId + ': ' + calloutEx.getMessage());
            }
        }

        if (!updateList.isEmpty()) {
            update updateList;
        }
    }
}

// public without sharing class paymentButtonfee {

//     /**
//      * Called by MembershipTrigger after insert.
//      * Creates Razorpay payment links and stores short_url
//      * in Membership__c.Razorpay_Ref__c
//      */

//     @future(callout=true)
//     public static void createPaymentLink(Set<Id> memberIds) {

//         if (memberIds == null || memberIds.isEmpty()) {
//             return;
//         }

//         List<Membership__c> updateList = new List<Membership__c>();

//         // Default ₹20,000 in paise
//         Integer paymentAmount = 2000000;

//         // Read from Custom Label
//         try {
//             if (!String.isBlank(System.Label.Membership_Payment_Amount)) {
//                 paymentAmount =
//                     Integer.valueOf(System.Label.Membership_Payment_Amount);
//             }
//         } catch (Exception ex) {
//             System.debug('Invalid label value: ' + ex.getMessage());
//         }

//         for (Id memberId : memberIds) {

//             try {

//                 HttpRequest req = new HttpRequest();

//                 req.setEndpoint('callout:Razorpay/v1/payment_links');
//                 req.setMethod('POST');

//                 req.setHeader('Content-Type', 'application/json');

//                 // Optional but recommended
//                 req.setTimeout(120000);

//                 Map<String, Object> body = new Map<String, Object>{

//                     'amount' => paymentAmount,
//                     'currency' => 'INR',
//                     'accept_partial' => false,
//                     'description' => 'Membership Payment',
//                     'reference_id' => String.valueOf(memberId),

//                     // Redirect after payment
//                     'callback_url' =>
//                         'https://momentum-app-8719--developer.sandbox.my.site.com/TTPS',

//                     'callback_method' => 'get'

//                     /*
//                     Optional fields:

//                     'notify' => new Map<String, Object>{
//                         'sms' => true,
//                         'email' => true
//                     },

//                     'reminder_enable' => true
//                     */
//                 };

//                 req.setBody(JSON.serialize(body));

//                 Http http = new Http();
//                 HttpResponse res = http.send(req);

//                 System.debug('Razorpay Response: ' + res.getBody());

//                 if (res.getStatusCode() == 200 ||
//                     res.getStatusCode() == 201) {

//                     Map<String, Object> responseMap =
//                         (Map<String, Object>)
//                         JSON.deserializeUntyped(res.getBody());

//                     String shortUrl =
//                         String.valueOf(responseMap.get('short_url'));

//                     if (!String.isBlank(shortUrl)) {

//                         updateList.add(
//                             new Membership__c(
//                                 Id = memberId,
//                                 Razorpay_Ref__c = shortUrl
//                             )
//                         );
//                     }

//                 } else {

//                     System.debug(
//                         'Razorpay Error | Status: ' +
//                         res.getStatusCode() +
//                         ' | Body: ' +
//                         res.getBody()
//                     );
//                 }

//             } catch (Exception e) {

//                 System.debug(
//                     'Payment link creation failed for Member: ' +
//                     memberId +
//                     ' | Error: ' +
//                     e.getMessage()
//                 );
//             }
//         }

//         // Bulk update once
//         if (!updateList.isEmpty()) {

//             try {
//                 update updateList;
//             } catch (Exception dmlEx) {

//                 System.debug(
//                     'Membership update failed: ' +
//                     dmlEx.getMessage()
//                 );
//             }
//         }
//     }
// }