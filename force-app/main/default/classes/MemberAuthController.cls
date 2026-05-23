// public without sharing class MemberAuthController {

//     public class AuthResponse {
//         @AuraEnabled public Boolean success;
//         @AuraEnabled public String message;
//         @AuraEnabled public Id contactId;
//         @AuraEnabled public String memberName;
//         @AuraEnabled public String email;
//         @AuraEnabled public String phone;
//         @AuraEnabled public String address;
//         @AuraEnabled public String membership;
//         @AuraEnabled public String status;
//         @AuraEnabled public Decimal amountPaid;
//         @AuraEnabled public String memberSince;
//         @AuraEnabled public String token;
//     }

//     public class ContactInput {
//         public String memberName;
//         public String email;
//         public String phone;
//         public String password;
//         public String idCardNumber;
//         public String idCardType;
//         public String address;
//         public String firstName;
//         public String lastName;
//     }

//     /* ─────────────────────────────────────────────────────
//        GET EVENTS
//     ───────────────────────────────────────────────────── */

//     @AuraEnabled(cacheable=true)
//     public static List<Event_Custom__c> getEvents() {

//         return [
//             SELECT Id,
//                    Name,
//                    Event_Date__c,
//                    Venue__c,
//                    Description__c,
//                    Event_Status__c,
//                    Registration_Count__c,
//                    Capacity__c,
//                    Event_Id__c
//             FROM Event_Custom__c
//             WHERE Event_Status__c = 'Active'
//             ORDER BY Event_Date__c ASC
//         ];
//     }

//     /* ─────────────────────────────────────────────────────
//        REGISTER MEMBER
//     ───────────────────────────────────────────────────── */

//     @AuraEnabled
//     public static Map<String, Object> registerMember(String memberData) {

//         Map<String, Object> result = new Map<String, Object>();

//         try {

//             if (String.isBlank(memberData)) {
//                 result.put('success', false);
//                 result.put('message', 'No data received.');
//                 return result;
//             }

//             ContactInput ci =
//                 (ContactInput) JSON.deserialize(
//                     memberData,
//                     ContactInput.class
//                 );

//             String fullName =
//                 String.isBlank(ci.memberName)
//                 ? ''
//                 : ci.memberName.trim();

//             if (String.isBlank(fullName)) {
//                 result.put('success', false);
//                 result.put('message', 'Full name is required.');
//                 return result;
//             }

//             if (fullName.contains(' ')) {

//                 ci.firstName = fullName.substringBefore(' ');
//                 ci.lastName  = fullName.substringAfter(' ');

//             } else {

//                 ci.firstName = 'Member';
//                 ci.lastName  = fullName;
//             }

//             if (
//                 String.isBlank(ci.email) ||
//                 String.isBlank(ci.password) ||
//                 String.isBlank(ci.idCardNumber)
//             ) {

//                 result.put('success', false);
//                 result.put(
//                     'message',
//                     'Email, password, and ID Card Number required.'
//                 );

//                 return result;
//             }

//             // Check duplicate email
//             List<Contact> existing = [
//                 SELECT Id
//                 FROM Contact
//                 WHERE Email = :ci.email
//                 LIMIT 1
//             ];

//             if (!existing.isEmpty()) {

//                 result.put('success', false);
//                 result.put('message', 'Email already registered.');

//                 return result;
//             }

//             // Get NGO Account
//             List<Account> accs = [
//                 SELECT Id
//                 FROM Account
//                 WHERE Name = 'NGO Members'
//                 LIMIT 1
//             ];

//             if (accs.isEmpty()) {

//                 result.put('success', false);
//                 result.put('message', 'System account not found.');

//                 return result;
//             }

//             // Create Contact
//             Contact con = new Contact(
//                 FirstName         = ci.firstName,
//                 LastName          = ci.lastName,
//                 Email             = ci.email,
//                 Phone             = ci.phone,
//                 AccountId         = accs[0].Id,
//                 Password__c       = hashPassword(ci.password),
//                 ID_Card_Number__c = ci.idCardNumber,
//                 ID_Card_Type__c   = ci.idCardType,
//                 MailingStreet     = ci.address
//             );

//             insert con;

//             // Create Membership
//             Membership__c membership = new Membership__c(
//                 Contact__c        = con.Id,
//                 Start_Date__c     = Date.today(),
//                 Status__c         = 'Active',
//                 Payment_Status__c = 'Pending'
//             );

//             insert membership;

//             result.put('success', true);
//             result.put(
//                 'message',
//                 'Registration successful! Please complete payment.'
//             );

//             result.put('contactId', con.Id);
//             result.put('membershipId', membership.Id);

//         } catch (Exception e) {

//             result.put('success', false);
//             result.put(
//                 'message',
//                 'Server error: ' + e.getMessage()
//             );
//         }

//         return result;
//     }
// //     @AuraEnabled
// // public static Map<String, Object> registerMember(String memberData) {

// //     Map<String, Object> result = new Map<String, Object>();

// //     try {

// //         // Validate request
// //         if (String.isBlank(memberData)) {

// //             result.put('success', false);
// //             result.put('message', 'No data received.');

// //             return result;
// //         }

// //         // Deserialize JSON
// //         ContactInput ci = (ContactInput) JSON.deserialize(
// //             memberData,
// //             ContactInput.class
// //         );

// //         // Full Name Validation
// //         String fullName = String.isBlank(ci.memberName)
// //             ? ''
// //             : ci.memberName.trim();

// //         if (String.isBlank(fullName)) {

// //             result.put('success', false);
// //             result.put('message', 'Full name is required.');

// //             return result;
// //         }

// //         // Split First & Last Name
// //         if (fullName.contains(' ')) {

// //             ci.firstName = fullName.substringBefore(' ');
// //             ci.lastName  = fullName.substringAfter(' ');

// //         } else {

// //             ci.firstName = fullName;
// //             ci.lastName  = 'Member';
// //         }

// //         // Required Fields Validation
// //         if (
// //             String.isBlank(ci.email) ||
// //             String.isBlank(ci.password) ||
// //             String.isBlank(ci.idCardNumber)
// //         ) {

// //             result.put('success', false);
// //             result.put(
// //                 'message',
// //                 'Email, password, and ID Card Number are required.'
// //             );

// //             return result;
// //         }

// //         // Duplicate Email Check
// //         List<Contact> existingContacts = [
// //             SELECT Id
// //             FROM Contact
// //             WHERE Email = :ci.email
// //             LIMIT 1
// //         ];

// //         if (!existingContacts.isEmpty()) {

// //             result.put('success', false);
// //             result.put('message', 'Email already registered.');

// //             return result;
// //         }

// //         // Get NGO Account
// //         List<Account> ngoAccounts = [
// //             SELECT Id
// //             FROM Account
// //             WHERE Name = 'NGO Members'
// //             LIMIT 1
// //         ];

// //         if (ngoAccounts.isEmpty()) {

// //             result.put('success', false);
// //             result.put('message', 'NGO Members account not found.');

// //             return result;
// //         }

// //         // Create Contact
// //         Contact con = new Contact();

// //         con.FirstName         = ci.firstName;
// //         con.LastName          = ci.lastName;
// //         con.Email             = ci.email;
// //         con.Phone             = ci.phone;
// //         con.AccountId         = ngoAccounts[0].Id;
// //         con.Password__c       = hashPassword(ci.password);
// //         con.ID_Card_Number__c = ci.idCardNumber;
// //         con.ID_Card_Type__c   = ci.idCardType;
// //         con.MailingStreet     = ci.address;

// //         insert con;

// //         // Create Membership
// //         Membership__c membership = new Membership__c();

// //         membership.Contact__c        = con.Id;
// //         membership.Start_Date__c     = Date.today();
// //         membership.Status__c         = 'Active';
// //         membership.Payment_Status__c = 'Pending';

// //         insert membership;

// //         // Success Response
// //         result.put('success', true);
// //         result.put(
// //             'message',
// //             'Registration successful! Please complete payment.'
// //         );

// //         result.put('contactId', con.Id);
// //         result.put('membershipId', membership.Id);

// //     } catch (DmlException dmlEx) {

// //         result.put('success', false);
// //         result.put(
// //             'message',
// //             'Database Error: ' + dmlEx.getDmlMessage(0)
// //         );

// //     } catch (Exception e) {

// //         result.put('success', false);
// //         result.put(
// //             'message',
// //             'Server Error: ' + e.getMessage()
// //         );
// //     }

// //     return result;
// // }

//     /* ─────────────────────────────────────────────────────
//        GET PAYMENT LINK
//     ───────────────────────────────────────────────────── */
// @AuraEnabled(cacheable=true)
// public static String getPaymentLink(Id membershipId) {

//     try {

//         if (membershipId == null) {
//             return null;
//         }

//         List<Membership__c> memberships = [

//             SELECT Razorpay_Ref__c
//             FROM Membership__c
//             WHERE Id = :membershipId
//             LIMIT 1
//         ];

//         if (
//             !memberships.isEmpty() &&
//             String.isNotBlank(memberships[0].Razorpay_Ref__c)
//         ) {

//             return memberships[0].Razorpay_Ref__c;
//         }

//         return null;

//     } catch (Exception e) {

//         System.debug(
//             'getPaymentLink Error => ' +
//             e.getMessage()
//         );

//         return null;
//     }
// }
//     /* ─────────────────────────────────────────────────────
//        LOGIN MEMBER
//     ───────────────────────────────────────────────────── */

//     @AuraEnabled
//     public static Map<String, Object> loginMember(
//         String email,
//         String password
//     ) {

//         Map<String, Object> result =
//             new Map<String, Object>();

//         List<Contact> cons = [

//             SELECT Id,
//                    Name,
//                    Email,
//                    Phone,
//                    MailingStreet,
//                    Password__c,
//                    CreatedDate
//             FROM Contact
//             WHERE Email = :email
//             LIMIT 1
//         ];

//         if (
//             cons.isEmpty() ||
//             cons[0].Password__c != hashPassword(password)
//         ) {

//             result.put('success', false);
//             result.put(
//                 'message',
//                 'Invalid email or password.'
//             );

//             return result;
//         }

//         Contact con = cons[0];

//         List<Membership__c> memberships = [

//             SELECT Id,
//                    Status__c,
//                    Start_Date__c,
//                    Amount__c
//             FROM Membership__c
//             WHERE Contact__c = :con.Id
//             ORDER BY CreatedDate DESC
//             LIMIT 1
//         ];

//         Membership__c membership =
//             memberships.isEmpty()
//             ? null
//             : memberships[0];

//         result.put('success', true);
//         result.put('contactId', con.Id);
//         result.put('memberName', con.Name);
//         result.put('memberEmail', con.Email);
//         result.put('memberPhone', con.Phone);
//         result.put('memberAddress', con.MailingStreet);

//         result.put(
//             'memberSince',
//             con.CreatedDate.format('MMM dd, yyyy')
//         );

//         result.put(
//             'memberId',
//             'NGO' + String.valueOf(con.Id).right(6)
//         );

//         result.put(
//             'memberStatus',
//             membership != null
//             ? membership.Status__c
//             : 'Active'
//         );

//         result.put(
//             'memberAmount',
//             membership != null
//             ? membership.Amount__c
//             : 0
//         );

//         return result;
//     }

//     /* ─────────────────────────────────────────────────────
//        FORGOT PASSWORD
//     ───────────────────────────────────────────────────── */

//     @AuraEnabled
//     public static AuthResponse forgotPassword(String email) {

//         AuthResponse response = new AuthResponse();

//         try {

//             if (String.isBlank(email)) {

//                 response.success = false;
//                 response.message = 'Email is required.';

//                 return response;
//             }

//             List<Contact> cons = [

//                 SELECT Id
//                 FROM Contact
//                 WHERE Email = :email
//                 LIMIT 1
//             ];

//             if (cons.isEmpty()) {

//                 response.success = false;
//                 response.message =
//                     'No account found with this email.';

//                 return response;
//             }

//             response.success = true;
//             response.message =
//                 'Account verified. Please enter new password.';

//         } catch (Exception e) {

//             response.success = false;
//             response.message =
//                 'Forgot password error: ' + e.getMessage();
//         }

//         return response;
//     }

//     /* ─────────────────────────────────────────────────────
//        RESET PASSWORD
//     ───────────────────────────────────────────────────── */

//     @AuraEnabled
//     public static AuthResponse resetPassword(
//         String email,
//         String newPassword
//     ) {

//         AuthResponse response = new AuthResponse();

//         try {

//             if (
//                 String.isBlank(email) ||
//                 String.isBlank(newPassword)
//             ) {

//                 response.success = false;
//                 response.message =
//                     'Email and password required.';

//                 return response;
//             }

//             List<Contact> cons = [

//                 SELECT Id,
//                        Password__c
//                 FROM Contact
//                 WHERE Email = :email
//                 LIMIT 1
//             ];

//             if (cons.isEmpty()) {

//                 response.success = false;
//                 response.message = 'Account not found.';

//                 return response;
//             }

//             Contact con = cons[0];

//             con.Password__c =
//                 hashPassword(newPassword);

//             update con;

//             response.success = true;
//             response.message =
//                 'Password reset successful.';

//         } catch (Exception e) {

//             response.success = false;
//             response.message =
//                 'Reset password error: ' + e.getMessage();
//         }

//         return response;
//     }

//     /* ─────────────────────────────────────────────────────
//        HELPER
//     ───────────────────────────────────────────────────── */

//     private static String hashPassword(String pwd) {

//         Blob hash = Crypto.generateDigest(
//             'SHA-256',
//             Blob.valueOf(pwd)
//         );

//         return EncodingUtil.convertToHex(hash);
//     }
// }
// public without sharing class MemberAuthController {

//     /* =========================================================
//        RESPONSE CLASS
//     ========================================================= */

//     public class AuthResponse {

//         @AuraEnabled public Boolean success;
//         @AuraEnabled public String  message;

//         @AuraEnabled public Id      contactId;

//         @AuraEnabled public String  memberName;
//         @AuraEnabled public String  email;
//         @AuraEnabled public String  phone;
//         @AuraEnabled public String  address;

//         @AuraEnabled public String  membership;
//         @AuraEnabled public String  status;

//         @AuraEnabled public Decimal amountPaid;
//         @AuraEnabled public String  memberSince;

//         @AuraEnabled public String  token;
//     }

//     /* =========================================================
//        INPUT CLASS
//     ========================================================= */

//     public class ContactInput {

//         public String memberName;
//         public String email;
//         public String phone;
//         public String password;

//         public String idCardNumber;
//         public String idCardType;

//         public String address;

//         public String firstName;
//         public String lastName;
//     }

//     /* =========================================================
//        GET EVENTS
//     ========================================================= */

//     @AuraEnabled(cacheable=true)
//     public static List<Event_Custom__c> getEvents() {

//         return [

//             SELECT Id,
//                    Name,
//                    Event_Date__c,
//                    Venue__c,
//                    Description__c,
//                    Event_Status__c,
//                    Registration_Count__c,
//                    Capacity__c,
//                    Event_Id__c

//             FROM Event_Custom__c

//             WHERE Event_Status__c = 'Active'

//             ORDER BY Event_Date__c ASC
//         ];
//     }

//     /* =========================================================
//        REGISTER MEMBER
//     ========================================================= */

//     @AuraEnabled
//     public static Map<String, Object> registerMember(
//         String memberData
//     ) {

//         Map<String, Object> result =
//             new Map<String, Object>();

//         try {

//             /* ---------------------------------------------
//                VALIDATE REQUEST
//             --------------------------------------------- */

//             if (String.isBlank(memberData)) {

//                 result.put('success', false);

//                 result.put(
//                     'message',
//                     'No data received.'
//                 );

//                 return result;
//             }

//             /* ---------------------------------------------
//                DESERIALIZE JSON
//             --------------------------------------------- */

//             ContactInput ci =
//                 (ContactInput) JSON.deserialize(
//                     memberData,
//                     ContactInput.class
//                 );

//             /* ---------------------------------------------
//                VALIDATE NAME
//             --------------------------------------------- */

//             String fullName =
//                 String.isBlank(ci.memberName)
//                 ? ''
//                 : ci.memberName.trim();

//             if (String.isBlank(fullName)) {

//                 result.put('success', false);

//                 result.put(
//                     'message',
//                     'Full name is required.'
//                 );

//                 return result;
//             }

//             /* ---------------------------------------------
//                SPLIT NAME
//             --------------------------------------------- */

//             if (fullName.contains(' ')) {

//                 ci.firstName =
//                     fullName.substringBefore(' ');

//                 ci.lastName =
//                     fullName.substringAfter(' ');

//             } else {

//                 ci.firstName = fullName;
//                 ci.lastName  = 'Member';
//             }

//             /* ---------------------------------------------
//                REQUIRED FIELD VALIDATION
//             --------------------------------------------- */

//             if (
//                 String.isBlank(ci.email) ||
//                 String.isBlank(ci.password) ||
//                 String.isBlank(ci.idCardNumber)
//             ) {

//                 result.put('success', false);

//                 result.put(
//                     'message',
//                     'Email, password and ID Card Number are required.'
//                 );

//                 return result;
//             }

//             /* ---------------------------------------------
//                NORMALIZE EMAIL
//             --------------------------------------------- */

//             String normalizedEmail =
//                 ci.email.trim().toLowerCase();

//             /* ---------------------------------------------
//                CHECK DUPLICATE EMAIL
//             --------------------------------------------- */

//             List<Contact> existingContacts = [

//                 SELECT Id

//                 FROM Contact

//                 WHERE Email = :normalizedEmail

//                 LIMIT 1
//             ];

//             if (!existingContacts.isEmpty()) {

//                 result.put('success', false);

//                 result.put(
//                     'message',
//                     'Email already registered.'
//                 );

//                 return result;
//             }

//             /* ---------------------------------------------
//                GET NGO ACCOUNT
//             --------------------------------------------- */

//             List<Account> ngoAccounts = [

//                 SELECT Id

//                 FROM Account

//                 WHERE Name = 'NGO Members'

//                 LIMIT 1
//             ];

//             if (ngoAccounts.isEmpty()) {

//                 result.put('success', false);

//                 result.put(
//                     'message',
//                     'NGO Members account not found.'
//                 );

//                 return result;
//             }

//             /* ---------------------------------------------
//                CREATE CONTACT
//             --------------------------------------------- */

//             Contact con = new Contact();

//             con.FirstName = ci.firstName;
//             con.LastName  = ci.lastName;

//             con.Email = normalizedEmail;

//             con.Phone     = ci.phone;
//             con.AccountId = ngoAccounts[0].Id;

//             con.Password__c =
//                 hashPassword(ci.password);

//             con.ID_Card_Number__c =
//                 ci.idCardNumber;

//             con.ID_Card_Type__c =
//                 ci.idCardType;

//             con.MailingStreet =
//                 ci.address;

//             insert con;

//             /* ---------------------------------------------
//                CREATE MEMBERSHIP
//             --------------------------------------------- */

//             Membership__c membership =
//                 new Membership__c();

//             membership.Contact__c =
//                 con.Id;

//             membership.Start_Date__c =
//                 Date.today();

//             membership.Status__c =
//                 'Pending';

//             membership.Payment_Status__c =
//                 'Pending';

//             insert membership;

//             /* ---------------------------------------------
//                SUCCESS RESPONSE
//             --------------------------------------------- */

//             result.put('success', true);

//             result.put(
//                 'message',
//                 'Registration successful.'
//             );

//             result.put(
//                 'contactId',
//                 con.Id
//             );

//             result.put(
//                 'membershipId',
//                 membership.Id
//             );

//         } catch (DmlException dmlEx) {

//             result.put('success', false);

//             result.put(
//                 'message',
//                 'Database Error: ' +
//                 dmlEx.getDmlMessage(0)
//             );

//         } catch (Exception e) {

//             result.put('success', false);

//             result.put(
//                 'message',
//                 'Server Error: ' +
//                 e.getMessage()
//             );
//         }

//         return result;
//     }

//     /* =========================================================
//        ACTIVATE MEMBERSHIP
//     ========================================================= */

//     @AuraEnabled
//     public static Map<String, Object> activateMembership(
//         Id membershipId,
//         String razorpayPaymentId
//     ) {

//         Map<String, Object> result =
//             new Map<String, Object>();

//         try {

//             if (membershipId == null) {

//                 result.put('success', false);

//                 result.put(
//                     'message',
//                     'Membership ID missing.'
//                 );

//                 return result;
//             }

//             Membership__c membership = [

//                 SELECT Id,
//                        Status__c,
//                        Payment_Status__c,
//                        Razorpay_Ref__c

//                 FROM Membership__c

//                 WHERE Id = :membershipId

//                 LIMIT 1
//             ];

//             membership.Status__c =
//                 'Active';

//             membership.Payment_Status__c =
//                 'Paid';

//             membership.Razorpay_Ref__c =
//                 razorpayPaymentId;

//             update membership;

//             result.put('success', true);

//             result.put(
//                 'message',
//                 'Membership activated successfully.'
//             );

//         } catch (Exception e) {

//             result.put('success', false);

//             result.put(
//                 'message',
//                 'Activation Error: ' +
//                 e.getMessage()
//             );
//         }

//         return result;
//     }

//     /* =========================================================
//        GET PAYMENT LINK
//     ========================================================= */

//     @AuraEnabled(cacheable=true)
//     public static String getPaymentLink(
//         Id membershipId
//     ) {

//         try {

//             if (membershipId == null) {
//                 return null;
//             }

//             List<Membership__c> memberships = [

//                 SELECT Razorpay_Ref__c

//                 FROM Membership__c

//                 WHERE Id = :membershipId

//                 LIMIT 1
//             ];

//             if (
//                 !memberships.isEmpty() &&
//                 String.isNotBlank(
//                     memberships[0].Razorpay_Ref__c
//                 )
//             ) {

//                 return memberships[0]
//                     .Razorpay_Ref__c;
//             }

//             return null;

//         } catch (Exception e) {

//             System.debug(
//                 'getPaymentLink Error => ' +
//                 e.getMessage()
//             );

//             return null;
//         }
//     }

//     /* =========================================================
//        LOGIN MEMBER
//     ========================================================= */

//     @AuraEnabled
//     public static Map<String, Object> loginMember(
//         String email,
//         String password
//     ) {

//         Map<String, Object> result =
//             new Map<String, Object>();

//         try {

//             if (
//                 String.isBlank(email) ||
//                 String.isBlank(password)
//             ) {

//                 result.put('success', false);

//                 result.put(
//                     'message',
//                     'Email and password required.'
//                 );

//                 return result;
//             }

//             String normalizedEmail =
//                 email.trim().toLowerCase();

//             List<Contact> cons = [

//                 SELECT Id,
//                        Name,
//                        Email,
//                        Phone,
//                        MailingStreet,
//                        Password__c,
//                        CreatedDate

//                 FROM Contact

//                 WHERE Email = :normalizedEmail

//                 LIMIT 1
//             ];

//             if (cons.isEmpty()) {

//                 result.put('success', false);

//                 result.put(
//                     'message',
//                     'Account not found.'
//                 );

//                 return result;
//             }

//             Contact con = cons[0];

//             if (
//                 con.Password__c !=
//                 hashPassword(password)
//             ) {

//                 result.put('success', false);

//                 result.put(
//                     'message',
//                     'Invalid password.'
//                 );

//                 return result;
//             }

//             List<Membership__c> memberships = [

//                 SELECT Id,
//                        Status__c,
//                        Start_Date__c,
//                        Amount__c,
//                        Payment_Status__c

//                 FROM Membership__c

//                 WHERE Contact__c = :con.Id

//                 ORDER BY CreatedDate DESC

//                 LIMIT 1
//             ];

//             Membership__c membership =
//                 memberships.isEmpty()
//                 ? null
//                 : memberships[0];

//             result.put('success', true);

//             result.put(
//                 'contactId',
//                 con.Id
//             );

//             result.put(
//                 'memberName',
//                 con.Name
//             );

//             result.put(
//                 'memberEmail',
//                 con.Email
//             );

//             result.put(
//                 'memberPhone',
//                 con.Phone
//             );

//             result.put(
//                 'memberAddress',
//                 con.MailingStreet
//             );

//             result.put(
//                 'memberSince',
//                 con.CreatedDate.format(
//                     'MMM dd, yyyy'
//                 )
//             );

//             result.put(
//                 'memberId',
//                 'NGO' +
//                 String.valueOf(con.Id).right(6)
//             );

//             result.put(
//                 'memberStatus',
//                 membership != null
//                 ? membership.Status__c
//                 : 'Pending'
//             );

//             result.put(
//                 'paymentStatus',
//                 membership != null
//                 ? membership.Payment_Status__c
//                 : 'Pending'
//             );

//             result.put(
//                 'memberAmount',
//                 membership != null
//                 ? membership.Amount__c
//                 : 0
//             );

//         } catch (Exception e) {

//             result.put('success', false);

//             result.put(
//                 'message',
//                 'Login Error: ' +
//                 e.getMessage()
//             );
//         }

//         return result;
//     }

//     /* =========================================================
//        FORGOT PASSWORD
//     ========================================================= */

//     @AuraEnabled
//     public static AuthResponse forgotPassword(
//         String email
//     ) {

//         AuthResponse response =
//             new AuthResponse();

//         try {

//             if (String.isBlank(email)) {

//                 response.success = false;

//                 response.message =
//                     'Email is required.';

//                 return response;
//             }

//             String normalizedEmail =
//                 email.trim().toLowerCase();

//             List<Contact> cons = [

//                 SELECT Id

//                 FROM Contact

//                 WHERE Email = :normalizedEmail

//                 LIMIT 1
//             ];

//             if (cons.isEmpty()) {

//                 response.success = false;

//                 response.message =
//                     'No account found with this email.';

//                 return response;
//             }

//             response.success = true;

//             response.message =
//                 'Account verified.';

//         } catch (Exception e) {

//             response.success = false;

//             response.message =
//                 'Forgot Password Error: ' +
//                 e.getMessage();
//         }

//         return response;
//     }

//     /* =========================================================
//        RESET PASSWORD
//     ========================================================= */

//     @AuraEnabled
//     public static AuthResponse resetPassword(
//         String email,
//         String newPassword
//     ) {

//         AuthResponse response =
//             new AuthResponse();

//         try {

//             if (
//                 String.isBlank(email) ||
//                 String.isBlank(newPassword)
//             ) {

//                 response.success = false;

//                 response.message =
//                     'Email and password required.';

//                 return response;
//             }

//             String normalizedEmail =
//                 email.trim().toLowerCase();

//             List<Contact> cons = [

//                 SELECT Id,
//                        Password__c

//                 FROM Contact

//                 WHERE Email = :normalizedEmail

//                 LIMIT 1
//             ];

//             if (cons.isEmpty()) {

//                 response.success = false;

//                 response.message =
//                     'Account not found.';

//                 return response;
//             }

//             Contact con = cons[0];

//             con.Password__c =
//                 hashPassword(newPassword);

//             update con;

//             response.success = true;

//             response.message =
//                 'Password reset successful.';

//         } catch (Exception e) {

//             response.success = false;

//             response.message =
//                 'Reset Password Error: ' +
//                 e.getMessage();
//         }

//         return response;
//     }

//     /* =========================================================
//        HASH PASSWORD
//     ========================================================= */

//     private static String hashPassword(
//         String password
//     ) {

//         Blob hash = Crypto.generateDigest(
//             'SHA-256',
//             Blob.valueOf(password)
//         );

//         return EncodingUtil.convertToHex(hash);
//     }
// }

public without sharing class MemberAuthController {

    public class AuthResponse {
        @AuraEnabled public Boolean success;
        @AuraEnabled public String  message;
        @AuraEnabled public Id      contactId;
        @AuraEnabled public String  memberName;
        @AuraEnabled public String  email;
        @AuraEnabled public String  phone;
        @AuraEnabled public String  address;
        @AuraEnabled public String  membership;
        @AuraEnabled public String  status;
        @AuraEnabled public Decimal amountPaid;
        @AuraEnabled public String  memberSince;
        @AuraEnabled public String  token;
    }

    public class ContactInput {
        public String memberName;
        public String email;
        public String phone;
        public String password;
        public String idCardNumber;
        public String idCardType;
        public String address;
        public String firstName;
        public String lastName;
    }

    /* ─────────────────────────────────────────────────────
       GET EVENTS
    ───────────────────────────────────────────────────── */
    @AuraEnabled(cacheable=true)
    public static List<Event_Custom__c> getEvents() {
        return [
            SELECT Id, Name, Event_Date__c, Venue__c, Description__c,
                   Event_Status__c, Registration_Count__c, Capacity__c, Event_Id__c
            FROM   Event_Custom__c
            WHERE  Event_Status__c = 'Active'
            ORDER BY Event_Date__c ASC
        ];
    }

    /* ─────────────────────────────────────────────────────
       REGISTER MEMBER
       Inserts Contact + Membership__c.
       MembershipTrigger (after insert) automatically calls
       paymentButtonfee.createPaymentLink — no direct call here.
       Returns membershipId so the LWC can poll getPaymentLink().
    ───────────────────────────────────────────────────── */
    @AuraEnabled
    public static Map<String, Object> registerMember(String memberData) {
        Map<String, Object> result = new Map<String, Object>();
        try {
            if (String.isBlank(memberData)) {
                result.put('success', false);
                result.put('message', 'No data received.');
                return result;
            }

            ContactInput ci = (ContactInput) JSON.deserialize(memberData, ContactInput.class);

            String fullName = String.isBlank(ci.memberName) ? '' : ci.memberName.trim();
            if (String.isBlank(fullName)) {
                result.put('success', false);
                result.put('message', 'Full name is required.');
                return result;
            }

            if (fullName.contains(' ')) {
                ci.firstName = fullName.substringBefore(' ');
                ci.lastName  = fullName.substringAfter(' ');
            } else {
                ci.firstName = 'Member';
                ci.lastName  = fullName;
            }

            if (String.isBlank(ci.email) || String.isBlank(ci.password) || String.isBlank(ci.idCardNumber)) {
                result.put('success', false);
                result.put('message', 'Email, password, and ID Card Number required.');
                return result;
            }

            List<Contact> existing = [SELECT Id FROM Contact WHERE Email = :ci.email LIMIT 1];
            if (!existing.isEmpty()) {
                result.put('success', false);
                result.put('message', 'Email already registered.');
                return result;
            }

            List<Account> accs = [SELECT Id FROM Account WHERE Name = 'NGO Members' LIMIT 1];
            if (accs.isEmpty()) {
                result.put('success', false);
                result.put('message', 'System account not found.');
                return result;
            }

            Contact con = new Contact(
                FirstName         = ci.firstName,
                LastName          = ci.lastName,
                Email             = ci.email,
                Phone             = ci.phone,
                AccountId         = accs[0].Id,
                Password__c       = hashPassword(ci.password),
                ID_Card_Number__c = ci.idCardNumber,
                ID_Card_Type__c   = ci.idCardType,
                MailingStreet     = ci.address
            );
            insert con;

            Membership__c membership = new Membership__c(
                Contact__c        = con.Id,
                Start_Date__c     = Date.today(),
                Status__c         = 'Active',
                Payment_Status__c = 'Pending'
            );
            // MembershipTrigger fires here → paymentButtonfee.createPaymentLink(...)
            insert membership;

            result.put('success',      true);
            result.put('message',      'Registration successful! Please complete payment.');
            result.put('contactId',    con.Id);
            result.put('membershipId', membership.Id);  // LWC polls this for Razorpay link

        } catch (Exception e) {
            result.put('success', false);
            result.put('message', 'Server error: ' + e.getMessage());
        }
        return result;
    }

    /* ─────────────────────────────────────────────────────
       GET PAYMENT LINK
       Polled by LWC every few seconds after registration.
       Returns Razorpay short_url once @future has written it.
    ───────────────────────────────────────────────────── */
    @AuraEnabled
    public static String getPaymentLink(Id membershipId) {
        if (membershipId == null) return null;
        List<Membership__c> memberships = [
            SELECT Razorpay_Ref__c
            FROM   Membership__c
            WHERE  Id = :membershipId
            LIMIT  1
        ];
        if (!memberships.isEmpty() && String.isNotBlank(memberships[0].Razorpay_Ref__c)) {
            return memberships[0].Razorpay_Ref__c;
        }
        return null;
    }

    /* ─────────────────────────────────────────────────────
       LOGIN MEMBER
    ───────────────────────────────────────────────────── */
    @AuraEnabled
    public static Map<String, Object> loginMember(String email, String password) {
        Map<String, Object> result = new Map<String, Object>();

        List<Contact> cons = [
            SELECT Id, Name, Email, Phone, Address__c, Password__c, CreatedDate
            FROM   Contact
            WHERE  Email = :email
            LIMIT  1
        ];

        if (cons.isEmpty() || cons[0].Password__c != hashPassword(password)) {
            result.put('success', false);
            result.put('message', 'Invalid email or password.');
            return result;
        }

        Contact con = cons[0];

        List<Membership__c> memberships = [
            SELECT Id, Status__c, Start_Date__c, Amount__c
            FROM   Membership__c
            WHERE  Contact__c = :con.Id
            ORDER BY CreatedDate DESC
            LIMIT  1
        ];

        Membership__c membership = memberships.isEmpty() ? null : memberships[0];

        result.put('success',       true);
        result.put('contactId',     con.Id);
        result.put('memberName',    con.Name);
        result.put('memberEmail',   con.Email);
        result.put('memberPhone',   con.Phone);
        result.put('memberAddress', con.Address__c);
        result.put('memberSince',   con.CreatedDate.format('MMM dd, yyyy'));
        result.put('memberId',      'NGO' + String.valueOf(con.Id).right(6));
        result.put('memberStatus',  membership != null ? membership.Status__c  : 'Active');
        result.put('memberAmount',  membership != null ? membership.Amount__c  : 0);

        return result;
    }

    /* ─────────────────────────────────────────────────────
       FORGOT PASSWORD
    ───────────────────────────────────────────────────── */
    @AuraEnabled
    public static AuthResponse forgotPassword(String email) {
        AuthResponse response = new AuthResponse();
        try {
            if (String.isBlank(email)) {
                response.success = false;
                response.message = 'Email is required.';
                return response;
            }
            List<Contact> cons = [SELECT Id FROM Contact WHERE Email = :email LIMIT 1];
            if (cons.isEmpty()) {
                response.success = false;
                response.message = 'No account found with this email.';
                return response;
            }
            response.success = true;
            response.message = 'Account verified. Please enter new password.';
        } catch (Exception e) {
            response.success = false;
            response.message = 'Forgot password error: ' + e.getMessage();
        }
        return response;
    }

    /* ─────────────────────────────────────────────────────
       RESET PASSWORD
    ───────────────────────────────────────────────────── */
    @AuraEnabled
    public static AuthResponse resetPassword(String email, String newPassword) {
        AuthResponse response = new AuthResponse();
        try {
            if (String.isBlank(email) || String.isBlank(newPassword)) {
                response.success = false;
                response.message = 'Email and password required.';
                return response;
            }
            List<Contact> cons = [SELECT Id, Password__c FROM Contact WHERE Email = :email LIMIT 1];
            if (cons.isEmpty()) {
                response.success = false;
                response.message = 'Account not found.';
                return response;
            }
            Contact con    = cons[0];
            con.Password__c = hashPassword(newPassword);
            update con;
            response.success = true;
            response.message = 'Password reset successful.';
        } catch (Exception e) {
            response.success = false;
            response.message = 'Reset password error: ' + e.getMessage();
        }
        return response;
    }

    /* ─────────────────────────────────────────────────────
       HELPER
    ───────────────────────────────────────────────────── */
    private static String hashPassword(String pwd) {
        Blob hash = Crypto.generateDigest('SHA-256', Blob.valueOf(pwd));
        return EncodingUtil.convertToHex(hash);
    }
}