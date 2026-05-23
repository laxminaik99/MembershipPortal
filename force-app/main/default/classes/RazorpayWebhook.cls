@RestResource(urlMapping='/razorpayWebhooks/*')
global without sharing class RazorpayWebhook {
    @HttpPost
    global static void handleWebhook() {
        RestRequest  req = RestContext.request;
        RestResponse res = RestContext.response;
        res.statusCode = 200;
        res.addHeader('Content-Type', 'application/json');
 
        try {
            String body = req.requestBody.toString();
            if (String.isBlank(body)) {
                res.responseBody = Blob.valueOf('{"step":"FAILED","reason":"Empty body"}');
                return;
            }
 
            Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(body);
            String eventType = (String) payload.get('event');
 
            if (eventType != 'payment_link.paid') {
                res.responseBody = Blob.valueOf('{"step":"IGNORED","reason":"Event: ' + eventType + '"}');
                return;
            }
 
            Map<String, Object> payloadData = (Map<String, Object>) payload.get('payload');
            if (payloadData == null) {
                res.responseBody = Blob.valueOf('{"step":"FAILED","reason":"Missing payload"}');
                return;
            }

            Map<String, Object> paymentLinkObj = (Map<String, Object>) payloadData.get('payment_link');
            Map<String, Object> paymentObj = (Map<String, Object>) payloadData.get('payment');

            if (paymentLinkObj == null || paymentObj == null) {
                res.responseBody = Blob.valueOf('{"step":"FAILED","reason":"Missing payment_link or payment object"}');
                return;
            }

            Map<String, Object> linkEntity = (Map<String, Object>) paymentLinkObj.get('entity');
            Map<String, Object> paymentEntity = (Map<String, Object>) paymentObj.get('entity');

            if (linkEntity == null || paymentEntity == null) {
                res.responseBody = Blob.valueOf('{"step":"FAILED","reason":"Missing entity"}');
                return;
            }
 
            String shortUrl    = (String) linkEntity.get('short_url');
            String referenceId = (String) linkEntity.get('reference_id');
            String paymentId     = (String) paymentEntity.get('id');
            String paymentMethod = (String) paymentEntity.get('method');
            Object createdAtObj = paymentEntity.get('created_at');
            
            if (String.isBlank(shortUrl) || String.isBlank(paymentId)) {
                res.responseBody = Blob.valueOf('{"step":"FAILED","reason":"Missing short_url or payment_id"}');
                return;
            }

            Long createdAt = Long.valueOf(String.valueOf(createdAtObj));
            DateTime paymentDate = DateTime.newInstance(createdAt * 1000);
 
            String result = DonorUpdateHelper.updateDonorStatus(
                shortUrl,
                referenceId,
                paymentMethod,
                paymentId,
                paymentDate
            );
            res.responseBody = Blob.valueOf(result);
 
        } catch (Exception e) {
            System.debug('Webhook Exception: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString());
            res.responseBody = Blob.valueOf('{"step":"EXCEPTION","error":"' + e.getMessage() + '"}');
        }
    }
}