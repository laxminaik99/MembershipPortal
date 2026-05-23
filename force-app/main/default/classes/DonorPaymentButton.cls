

// public with sharing class DonorPaymentButton {

//     @future(callout=true)
//     public static void createPaymentLink(Set<Id> oppIds) {

//         try {
//               System.debug('BEFORE createPaymentLink');

//             List<Opportunity> oppRecords = [
//                 SELECT Id, Name, Amount
//                 FROM Opportunity
//                 WHERE Id IN :oppIds
//             ];

//             List<Opportunity> oppsToUpdate = new List<Opportunity>();

//             for (Opportunity opp : oppRecords) {

//                 try {

//                     if (opp.Amount == null || opp.Amount <= 0) {
//                         continue;
//                     }

//                     HttpRequest req = new HttpRequest();

//                     // ✅ Named Credential usage
//                     req.setEndpoint('callout:Razorpay/v1/payment_links');
//                     req.setMethod('POST');
//                     req.setHeader('Content-Type', 'application/json');

//                     Long amountInPaise = Math.round(opp.Amount * 100);

//                     Map<String, Object> body = new Map<String, Object>{
//                         'amount' => amountInPaise,
//                         'currency' => 'INR',
//                         'accept_partial' => false,
//                         'description' => 'Donation: ' + opp.Name,
//                         'reference_id' => opp.Id,

//                         'callback_url' => 'https://momentum-app-8719--developer.sandbox.my.site.com/TTPS',
//     'callback_method' => 'Get'
//                     };
                    

//                     req.setBody(JSON.serialize(body));

//                     HttpResponse res = new Http().send(req);

//                     System.debug('STATUS=' + res.getStatusCode());
//                     System.debug('BODY=' + res.getBody());

//                     if (res.getStatusCode() != 200 && res.getStatusCode() != 201) {
//                         System.debug('Razorpay Error: ' + res.getBody());
//                         continue;
//                     }

//                     Map<String, Object> responseMap =
//                         (Map<String, Object>) JSON.deserializeUntyped(res.getBody());

//                     String shortUrl = (String) responseMap.get('short_url');

//                     if (String.isNotBlank(shortUrl)) {
//                         opp.Razorpay_Ref__c = shortUrl;
//                         oppsToUpdate.add(opp);
//                     }

//                 } catch (Exception ex) {

//     System.debug('======================');
//     System.debug('OPP ERROR');
//     System.debug('Opp Id: ' + opp.Id);
//     System.debug('Message: ' + ex.getMessage());
//     System.debug('Stack: ' + ex.getStackTraceString());
//     System.debug('======================');

// }
//             }

//             if (!oppsToUpdate.isEmpty()) {
//                 update oppsToUpdate;
//             }

//         } catch (Exception e) {
//             System.debug('FATAL: ' + e.getMessage());
//         }
//     }
// }

public with sharing class DonorPaymentButton {

    @future(callout=true)
    public static void createPaymentLink(Set<Id> oppIds) {

        try {

            System.debug('BEFORE createPaymentLink');

            if (oppIds == null || oppIds.isEmpty()) {
                return;
            }

            List<Opportunity> oppRecords = [
                SELECT Id, Name, Amount
                FROM Opportunity
                WHERE Id IN :oppIds
            ];

            List<Opportunity> oppsToUpdate = new List<Opportunity>();

            for (Opportunity opp : oppRecords) {

                try {

                    // Skip invalid amounts
                    if (opp.Amount == null || opp.Amount <= 0) {
                        System.debug('Invalid amount for Opp: ' + opp.Id);
                        continue;
                    }

                    HttpRequest req = new HttpRequest();

                    // Named Credential
                    req.setEndpoint('callout:Razorpay/v1/payment_links');
                    req.setMethod('POST');

                    req.setHeader('Content-Type', 'application/json');

                    // Optional timeout
                    req.setTimeout(120000);

                    // Convert rupees to paise
                    Long amountInPaise = Math.round(opp.Amount * 100);

                    Map<String, Object> body =
                        new Map<String, Object>{

                        'amount' => amountInPaise,
                        'currency' => 'INR',
                        'accept_partial' => false,
                        'description' => 'Donation: ' + opp.Name,
                        'reference_id' => opp.Id

                        
//                             'callback_url' =>
// 'https://momentum-app-8719--developer.sandbox.my.site.com/TTPS/apex/RazorpayRedirect',

//                         // MUST be uppercase
//                         'callback_method' => 'GET'
                    };

                    String requestBody = JSON.serialize(body);

                    System.debug('REQUEST BODY => ' + requestBody);

                    req.setBody(requestBody);

                    Http http = new Http();

                    HttpResponse res = http.send(req);

                    System.debug('STATUS => ' + res.getStatusCode());
                    System.debug('RESPONSE => ' + res.getBody());

                    // Success
                    if (res.getStatusCode() == 200 ||
                        res.getStatusCode() == 201) {

                        Map<String, Object> responseMap =
                            (Map<String, Object>)
                            JSON.deserializeUntyped(res.getBody());

                        String shortUrl =
                            String.valueOf(responseMap.get('short_url'));

                        if (String.isNotBlank(shortUrl)) {

                            oppsToUpdate.add(
                                new Opportunity(
                                    Id = opp.Id,
                                    Razorpay_Ref__c = shortUrl
                                )
                            );

                            System.debug(
                                'Payment link created: ' + shortUrl
                            );
                        }

                    } else {

                        System.debug(
                            'Razorpay Error => ' +
                            res.getStatusCode()
                        );

                        System.debug(
                            'Error Body => ' +
                            res.getBody()
                        );
                    }

                } catch (Exception ex) {

                    System.debug('======================');
                    System.debug('OPP ERROR');
                    System.debug('Opp Id => ' + opp.Id);
                    System.debug('Message => ' + ex.getMessage());
                    System.debug('Stack => ' + ex.getStackTraceString());
                    System.debug('======================');
                     throw new AuraHandledException(
        'SERVER ERROR: ' + ex.getMessage()
    );
                }
            }

            // Update all Opportunities together
            if (!oppsToUpdate.isEmpty()) {

                try {

                    update oppsToUpdate;

                    System.debug(
                        'Updated Opportunities => ' +
                        oppsToUpdate.size()
                    );

                } catch (Exception dmlEx) {

                    System.debug(
                        'UPDATE ERROR => ' +
                        dmlEx.getMessage()
                    );
                }
            }

        } catch (Exception e) {

            System.debug('FATAL ERROR => ' + e.getMessage());

            System.debug(
                'FATAL STACK => ' +
                e.getStackTraceString()
            );
        }
    }
}