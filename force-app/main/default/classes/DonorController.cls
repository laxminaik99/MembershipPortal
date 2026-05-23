// /**
//  * @description Controller for Donor Form LWC
//  */
// public with sharing class DonorController {
    
//     /**
//      * @description Get Account Id by Name
//      * @param accountName Name of the Account
//      * @return Id of the Account
//      */
//     @AuraEnabled(cacheable=true)
//     public static Id getAccountId(String accountName) {
//         List<Account> accs = [
//             SELECT Id 
//             FROM Account 
//             WHERE Name = :accountName 
//             WITH USER_MODE 
//             LIMIT 1
//         ];
//         if(accs.isEmpty()) {
//             throw new AuraHandledException('Account "' + accountName + '" not found.');
//         }
//         return accs[0].Id;
//     }

//     /**
//      * @description Save Donor Contact and create Opportunity record
//      * @param request DonorRequest wrapper from LWC
//      * @return Map with donorId and opportunityId
//      */
//     @AuraEnabled
//     public static Map<String, String> saveDonorAndReceipt(DonorRequest request) {
//         try {
//             // 1. Upsert Contact using Email
//             Contact con;
//            List<Contact> existingCons = [
//     SELECT Id, LastName, Email, Phone,
//            ID_Card_Type__c,
//            ID_Card_Number__c
//     FROM Contact
//     WHERE Email = :request.email
//        OR Phone = :request.phone
//        OR (
//             ID_Card_Type__c = :request.idCardType
//             AND
//             ID_Card_Number__c = :request.idCardNumber
//           )
//     WITH USER_MODE
//     LIMIT 1
// ];
//             if(!existingCons.isEmpty()) {
//                 con = existingCons[0];
//                 con.LastName = request.donorName;
//                 con.Phone = request.phone;
//                 con.MailingStreet = request.address;
//                 con.ID_Card_Type__c = request.idCardType;
//                 con.ID_Card_Number__c = request.idCardNumber;
//                 Database.update(con, false, AccessLevel.USER_MODE);
//             } else {
//                 con = new Contact(
//                     LastName = request.donorName,
//                     Email = request.email,
//                     Phone = request.phone,
//                     MailingStreet = request.address,
//                     ID_Card_Type__c = request.idCardType,
//                     ID_Card_Number__c = request.idCardNumber
//                 );
//                 Database.insert(con, false, AccessLevel.USER_MODE);
//             }

//             // 2. Create Opportunity
//             Opportunity opp = new Opportunity(
//                 Name = request.opportunityName,
//                 AccountId = request.accountId,
//                 ContactId = con.Id,
//                 Amount = request.donationAmount,
//                 CloseDate = request.closeDate,
//                 StageName = request.stage,
//                 Probability = request.probability,
//                 Description = request.description,
//                 Payment_Method__c = request.paymentMethod, // Add this custom field
//                 Razorpay_Ref__c = request.razorpayRef,
//                 Receipt_Sent__c = request.receiptSent
//             );
            
//             Database.insert(opp, false, AccessLevel.USER_MODE);

//             return new Map<String, String>{
//                 'donorId' => con.Id,
//                 'opportunityId' => opp.Id,
//                 'success' => 'true',
//                 'message' => 'Donation recorded successfully'
//             };

//         } catch (Exception e) {
//             throw new AuraHandledException(e.getMessage());
//         }
//     }
// }

/**2 nd
 * @description Controller for Donor Form LWC
 */
public without sharing class DonorController {

    /**
     * @description Wrapper class to pass data from LWC to Apex
     */
    public class DonorRequest {
        @AuraEnabled public String donorName { get; set; }
        @AuraEnabled public String idCardType { get; set; }
        @AuraEnabled public String idCardNumber { get; set; }
        @AuraEnabled public String email { get; set; }
        @AuraEnabled public String phone { get; set; }
        @AuraEnabled public String address { get; set; }
        @AuraEnabled public String opportunityName { get; set; }
        @AuraEnabled public String accountId { get; set; }
        @AuraEnabled public Decimal donationAmount { get; set; }
        @AuraEnabled public Date closeDate { get; set; }
        @AuraEnabled public String stage { get; set; }
        @AuraEnabled public Decimal probability { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public String paymentMethod { get; set; }
        @AuraEnabled public String razorpayRef { get; set; }
        @AuraEnabled public Boolean receiptSent { get; set; }
    }

    /**
     * @description Get Account Id by Name
     */
    @AuraEnabled(cacheable=true)
    public static Id getAccountId(String accountName) {
        List<Account> accs = [
            SELECT Id
            FROM Account
            WHERE Name = :accountName
            WITH USER_MODE
            LIMIT 1
        ];
        if(accs.isEmpty()) {
            throw new AuraHandledException('Account "' + accountName + '" not found.');
        }
        return accs[0].Id;
    }

    /**
     * @description Save Donor Contact and create Opportunity record
     * @return Map with donorId and opportunityId for Razorpay redirect
     */
@AuraEnabled
public static Map<String, String> saveDonorAndReceipt(DonorRequest request) {
    try {
        if (request == null) throw new AuraHandledException('Request cannot be null');
        if (String.isBlank(request.donorName) || request.donationAmount == null || request.donationAmount < 500) {
            throw new AuraHandledException('Donor name and minimum ₹500 required');
        }

        Map<String, String> nameParts = splitName(request.donorName);
        String firstName = nameParts.get('firstName');
        String lastName = nameParts.get('lastName');

        // 1. Upsert Contact
        Contact con;
        List<Contact> existingCons = [
            SELECT Id, FirstName, LastName, Email, Phone, AccountId, ID_Card_Type__c, ID_Card_Number__c
            FROM Contact
            WHERE Email = :request.email OR Phone = :request.phone
               OR (ID_Card_Type__c = :request.idCardType AND ID_Card_Number__c = :request.idCardNumber)
            WITH USER_MODE LIMIT 1
        ];

        if(!existingCons.isEmpty()) {
            con = existingCons[0];
            con.FirstName = firstName;
            con.LastName = lastName;
            con.Phone = request.phone;
            con.Email = request.email;
            con.MailingStreet = request.address;
            con.ID_Card_Type__c = request.idCardType;
            con.ID_Card_Number__c = request.idCardNumber;
            if(String.isNotBlank(request.accountId) && con.AccountId == null && UserInfo.getUserType()!= 'Guest') {
                con.AccountId = request.accountId;
            }
            Database.update(con, false); // Removed AccessLevel.USER_MODE
        } else {
            con = new Contact(
                FirstName = firstName,
                LastName = lastName,
                Email = request.email,
                Phone = request.phone,
                MailingStreet = request.address,
                ID_Card_Type__c = request.idCardType,
                ID_Card_Number__c = request.idCardNumber
            );
            if(String.isNotBlank(request.accountId) && UserInfo.getUserType()!= 'Guest') {
                con.AccountId = request.accountId;
            }
            Database.insert(con, false); // Removed AccessLevel.USER_MODE
        }

        // 2. Create Opportunity
        Opportunity opp = new Opportunity(
            Name = request.opportunityName,
            ContactId = con.Id,
            Amount = request.donationAmount,
            CloseDate = request.closeDate!= null? request.closeDate : Date.today(),
            StageName = String.isNotBlank(request.stage)? request.stage : 'Prospecting',
            Probability = request.probability!= null? request.probability : 10,
            Description = request.description,
            Payment_Method__c = request.paymentMethod,
            Razorpay_Ref__c = request.razorpayRef,
            Receipt_Sent__c = request.receiptSent!= null? request.receiptSent : false,
            LeadSource = 'Website',
            Type = 'Donation',
            Payment_Status__c = 'Pending'
        );

        if(String.isNotBlank(request.accountId) && UserInfo.getUserType()!= 'Guest') {
            opp.AccountId = request.accountId;
        }

        // >>> THIS IS THE FIX - REPLACE YOUR OLD Database.insert LINE WITH THIS BLOCK <<<
        Database.SaveResult oppResult = Database.insert(opp, false);
        if (!oppResult.isSuccess()) {
            String errMsg = '';
            for(Database.Error err : oppResult.getErrors()) {
                errMsg += err.getStatusCode() + ': ' + err.getMessage() + '; ';
            }
            throw new AuraHandledException('Opportunity insert failed: ' + errMsg);
        }
        // >>> END OF FIX <<<

        return new Map<String, String>{
            'donorId' => con.Id,
            'opportunityId' => opp.Id,
            'success' => 'true',
            'message' => 'Donation recorded successfully. Generating payment link...'
        };

    } catch (Exception e) {
        throw new AuraHandledException(e.getMessage());
    }
}
    // Helper method inside DonorController
private static Map<String, String> splitName(String fullName) {
    Map<String, String> nameMap = new Map<String, String>();

    if (String.isBlank(fullName)) {
        nameMap.put('firstName', '');
        nameMap.put('lastName', '[No Name]');
        return nameMap;
    }

    String trimmed = fullName.trim().replaceAll('\\s+', ' '); // remove extra spaces
    List<String> parts = trimmed.split(' ');

    if (parts.size() == 1) {
        // Only one name entered → use as LastName
        nameMap.put('firstName', '');
        nameMap.put('lastName', parts[0]);
    } else {
        // First word = FirstName, rest = LastName
        nameMap.put('firstName', parts[0]);
        nameMap.put('lastName', trimmed.substringAfter(' '));
    }

    return nameMap;
}


    /**
     * @description Poll this from LWC to get Razorpay link after @future completes
     * Called every 1s until Razorpay_Ref__c is populated
     */
   @AuraEnabled // DELETE cacheable=true
public static String getRazorpayLink(Id oppId) {
    System.debug('getRazorpayLink called with oppId: ' + oppId); // Add this line
    if (oppId == null) return null;
    List<Opportunity> opps = [
        SELECT Id, Razorpay_Ref__c
        FROM Opportunity
        WHERE Id = :oppId
        // DELETE: WITH USER_MODE
        LIMIT 1
    ];
    System.debug('Found opps: ' + opps); // Add this line
    return!opps.isEmpty()? opps[0].Razorpay_Ref__c : null;
}

    /**
     * @description Get payment status for thank you page
     */
    @AuraEnabled(cacheable=true)
    public static Opportunity getOpportunityStatus(Id oppId) {
        return [
            SELECT Id, Name, Amount, Payment_Status__c, StageName, CloseDate, Razorpay_Ref__c
            FROM Opportunity
            WHERE Id = :oppId
           // WITH USER_MODE
            LIMIT 1
        ];
    }
}

// public without sharing class DonorController {

//     /**
//      * Wrapper class for LWC request
//      */
//     public class DonorRequest {

//         @AuraEnabled public String donorName { get; set; }
//         @AuraEnabled public String idCardType { get; set; }
//         @AuraEnabled public String idCardNumber { get; set; }
//         @AuraEnabled public String email { get; set; }
//         @AuraEnabled public String phone { get; set; }
//         @AuraEnabled public String address { get; set; }
//         @AuraEnabled public String opportunityName { get; set; }
//         @AuraEnabled public Id accountId { get; set; }
//         @AuraEnabled public Decimal donationAmount { get; set; }
//         @AuraEnabled public String closeDate { get; set; }
//         @AuraEnabled public String stage { get; set; }
//         @AuraEnabled public Decimal probability { get; set; }
//         @AuraEnabled public String description { get; set; }
//         @AuraEnabled public String paymentMethod { get; set; }
//         @AuraEnabled public String razorpayRef { get; set; }
//         @AuraEnabled public Boolean receiptSent { get; set; }
//     }

//     /**
//      * Get Account Id by Name
//      */
//     @AuraEnabled(cacheable=true)
//     public static Id getAccountId(String accountName) {

//         List<Account> accs = [
//             SELECT Id
//             FROM Account
//             WHERE Name = :accountName
//             LIMIT 1
//         ];

//         if (accs.isEmpty()) {

//             throw new AuraHandledException(
//                 'Account "' + accountName + '" not found.'
//             );
//         }

//         return accs[0].Id;
//     }

//     /**
//      * Save Donor + Opportunity
//      */
//     @AuraEnabled
//     public static Map<String, String> saveDonorAndReceipt(
//         DonorRequest request
//     ) {

//         try {

//             System.debug(
//                 'REQUEST => ' + JSON.serialize(request)
//             );

//             if (request == null) {

//                 throw new AuraHandledException(
//                     'Request cannot be null'
//                 );
//             }

//             if (
//                 String.isBlank(request.donorName) ||
//                 request.donationAmount == null ||
//                 request.donationAmount < 500
//             ) {

//                 throw new AuraHandledException(
//                     'Donor name and minimum ₹500 required'
//                 );
//             }

//             /*
//              * Split donor name
//              */
//             Map<String, String> nameParts =
//                 splitName(request.donorName);

//             String firstName =
//                 nameParts.get('firstName');

//             String lastName =
//                 nameParts.get('lastName');

//             Contact con;

//             /*
//              * Find existing contact
//              */
//             List<Contact> existingCons = [
//                 SELECT Id,
//                        FirstName,
//                        LastName,
//                        Email,
//                        Phone,
//                        AccountId,
//                        ID_Card_Type__c,
//                        ID_Card_Number__c
//                 FROM Contact
//                 WHERE Email = :request.email
//                    OR Phone = :request.phone
//                    OR (
//                         ID_Card_Type__c = :request.idCardType
//                         AND ID_Card_Number__c =
//                             :request.idCardNumber
//                    )
//                 LIMIT 1
//             ];

//             /*
//              * Update existing contact
//              */
//             if (!existingCons.isEmpty()) {

//                 con = existingCons[0];

//                 con.FirstName = firstName;
//                 con.LastName = lastName;
//                 con.Email = request.email;
//                 con.Phone = request.phone;
//                 con.MailingStreet = request.address;
//                 con.ID_Card_Type__c =
//                     request.idCardType;

//                 con.ID_Card_Number__c =
//                     request.idCardNumber;

//                 if (
//                     request.accountId != null &&
//                     con.AccountId == null &&
//                     UserInfo.getUserType() != 'Guest'
//                 ) {

//                     con.AccountId =
//                         request.accountId;
//                 }

//                 System.debug('Updating Contact');

//                 Database.SaveResult conUpdateResult =
//                     Database.update(con, false);

//                 if (!conUpdateResult.isSuccess()) {

//                     String errMsg = '';

//                     for (
//                         Database.Error err :
//                         conUpdateResult.getErrors()
//                     ) {

//                         errMsg +=
//                             err.getStatusCode() +
//                             ': ' +
//                             err.getMessage() +
//                             '; ';
//                     }

//                     throw new AuraHandledException(
//                         'Contact update failed: ' +
//                         errMsg
//                     );
//                 }

//             } else {

//                 /*
//                  * Create new contact
//                  */
//                 con = new Contact(
//                     FirstName = firstName,
//                     LastName = lastName,
//                     Email = request.email,
//                     Phone = request.phone,
//                     MailingStreet = request.address,
//                     ID_Card_Type__c =
//                         request.idCardType,
//                     ID_Card_Number__c =
//                         request.idCardNumber
//                 );

//                 if (
//                     request.accountId != null &&
//                     UserInfo.getUserType() != 'Guest'
//                 ) {

//                     con.AccountId =
//                         request.accountId;
//                 }

//                 System.debug('Creating Contact');

//                 Database.SaveResult conInsertResult =
//                     Database.insert(con, false);

//                 if (!conInsertResult.isSuccess()) {

//                     String errMsg = '';

//                     for (
//                         Database.Error err :
//                         conInsertResult.getErrors()
//                     ) {

//                         errMsg +=
//                             err.getStatusCode() +
//                             ': ' +
//                             err.getMessage() +
//                             '; ';
//                     }

//                     throw new AuraHandledException(
//                         'Contact insert failed: ' +
//                         errMsg
//                     );
//                 }
//             }

//             System.debug(
//                 'Contact Id => ' + con.Id
//             );

//             /*
//              * Create Opportunity
//              */
//             Opportunity opp =
//                 new Opportunity(

//                     Name =
//                         String.isNotBlank(
//                             request.opportunityName
//                         )
//                         ? request.opportunityName
//                         : 'Website Donation',

//                     Amount =
//                         request.donationAmount,

//                     CloseDate =
//     String.isNotBlank(request.closeDate)
//     ? Date.valueOf(request.closeDate)
//     : Date.today(),

//                     StageName =
//                         String.isNotBlank(request.stage)
//                         ? request.stage
//                         : 'Closed Won',

//                     Probability =
//                         request.probability != null
//                         ? request.probability
//                         : 10,

//                     Description =
//                         request.description,

//                     Payment_Method__c =
//                         request.paymentMethod,

//                     Razorpay_Ref__c =
//                         request.razorpayRef,

//                     Receipt_Sent__c =
//                         request.receiptSent != null
//                         ? request.receiptSent
//                         : false,

//                     LeadSource = 'Website',

//                     Type = 'Donation',

//                     Payment_Status__c = 'Pending'
//                 );

//             if (
//                 request.accountId != null &&
//                 UserInfo.getUserType() != 'Guest'
//             ) {

//                 opp.AccountId =
//                     request.accountId;
//             }

//             System.debug(
//                 'OPPORTUNITY => ' +
//                 JSON.serialize(opp)
//             );

//             System.debug('Creating Opportunity');

//             Database.SaveResult oppResult =
//                 Database.insert(opp, false);

//             if (!oppResult.isSuccess()) {

//                 String errMsg = '';

//                 for (
//                     Database.Error err :
//                     oppResult.getErrors()
//                 ) {

//                     errMsg +=
//                         err.getStatusCode() +
//                         ': ' +
//                         err.getMessage() +
//                         '; ';
//                 }

//                 throw new AuraHandledException(
//                     'Opportunity insert failed: ' +
//                     errMsg
//                 );
//             }

//             /*
//              * Assign inserted Id
//              */
//             opp.Id = oppResult.getId();

//             System.debug(
//                 'Opportunity Id => ' +
//                 opp.Id
//             );

//             /*
//              * Generate Razorpay Payment Link
//              */
//             // DonorPaymentButton.createPaymentLink(
//             //     new Set<Id>{ opp.Id }
//             // );

//             /*
//              * Create Opportunity Contact Role
//              */
//             OpportunityContactRole ocr =
//                 new OpportunityContactRole(
//                     OpportunityId = opp.Id,
//                     ContactId = con.Id,
//                     Role = 'Donor',
//                     IsPrimary = true
//                 );

//             insert ocr;

//             return new Map<String, String>{
//                 'success' => 'true',
//                 'message' =>
//                     'Donation recorded successfully',
//                 'donorId' => con.Id,
//                 'opportunityId' => opp.Id
//             };

//         } catch (Exception e) {

//             System.debug(
//                 'ERROR => ' + e.getMessage()
//             );

//             System.debug(
//                 'STACK => ' +
//                 e.getStackTraceString()
//             );

//             throw new AuraHandledException(
//                 'ACTUAL ERROR => ' +
//                 e.getMessage()
//             );
//         }
//     }

//     /**
//      * Split Full Name
//      */
//     private static Map<String, String> splitName(
//         String fullName
//     ) {

//         Map<String, String> nameMap =
//             new Map<String, String>();

//         if (String.isBlank(fullName)) {

//             nameMap.put('firstName', '');
//             nameMap.put('lastName', '[No Name]');

//             return nameMap;
//         }

//         String trimmed =
//             fullName.trim().replaceAll('\\s+', ' ');

//         List<String> parts =
//             trimmed.split(' ');

//         if (parts.size() == 1) {

//             nameMap.put('firstName', '');
//             nameMap.put('lastName', parts[0]);

//         } else {

//             nameMap.put(
//                 'firstName',
//                 parts[0]
//             );

//             nameMap.put(
//                 'lastName',
//                 trimmed.substringAfter(' ')
//             );
//         }

//         return nameMap;
//     }

//     /**
//      * Poll Razorpay Link
//      */
//     @AuraEnabled
//     public static String getRazorpayLink(
//         Id oppId
//     ) {

//         System.debug(
//             'getRazorpayLink called with oppId: ' +
//             oppId
//         );

//         if (oppId == null) {
//             return null;
//         }

//         List<Opportunity> opps = [
//             SELECT Id,
//                    Razorpay_Ref__c
//             FROM Opportunity
//             WHERE Id = :oppId
//             LIMIT 1
//         ];

//         System.debug(
//             'Found opps => ' + opps
//         );

//         return !opps.isEmpty()
//             ? opps[0].Razorpay_Ref__c
//             : null;
//     }

//     /**
//      * Get Opportunity Status
//      */
//     @AuraEnabled(cacheable=true)
//     public static Opportunity getOpportunityStatus(
//         Id oppId
//     ) {

//         return [
//             SELECT Id,
//                    Name,
//                    Amount,
//                    Payment_Status__c,
//                    StageName,
//                    CloseDate,
//                    Razorpay_Ref__c
//             FROM Opportunity
//             WHERE Id = :oppId
//             LIMIT 1
//         ];
//     }
// }