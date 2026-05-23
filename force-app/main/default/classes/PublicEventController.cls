/**
 * @description Controller for Public Event List LWC.
 *              Uses WITHOUT SHARING so Guest Site users can query events.
 *              Donation saves a Contact + Opportunity using the same pattern
 *              as DonorController.saveDonorAndReceipt().
 */
public without sharing class PublicEventController {

    /**
     * @description Inner class wrapping guest donation form fields.
     *              Keeps submitGuestDonation() within the 4-param PMD threshold.
     */
    public class DonationRequest {
        /** @description The Id of the Event_Custom__c record being donated to. */
        @AuraEnabled public String eventId       { get; set; }
        /** @description Full name of the donor. */
        @AuraEnabled public String donorName     { get; set; }
        /** @description Email address of the donor. */
        @AuraEnabled public String email         { get; set; }
        /** @description Phone number of the donor. */
        @AuraEnabled public String phone         { get; set; }
        /** @description Donation amount as a string (converted to Decimal in Apex). */
        @AuraEnabled public String amount        { get; set; }
        /** @description Payment method chosen by the donor. */
        @AuraEnabled public String paymentMethod { get; set; }
        /** @description Optional support message from the donor. */
        @AuraEnabled public String message       { get; set; }
    }

    /**
     * @description Returns all non-completed events for the public Home page tab.
     *              Ordered by Event Date ascending so soonest events appear first.
     * @return List of Event_Custom__c records that are not yet completed.
     */
    @AuraEnabled(cacheable=true)
    public static List<Event_Custom__c> getActiveEvents() {
        // if (!Schema.sObjectType.Event_Custom__c.isAccessible()) {
        //     throw new AuraHandledException('You do not have permission to view events.');
        // }
        return [
            SELECT Id,
               Name,
               Event_Date__c,
               Description__c,
               Event_Id__c,
               Venue__c,
              // Event_Status__c,
               Event_Status1__c,
               Registration_Count__c,
               Capacity__c
        FROM Event_Custom__c
        WHERE Event_Status1__c = 'Active' OR Event_Status1__c = 'Ongoing'
        ORDER BY Event_Date__c ASC
        ];
    }

    /**
     * @description Accepts a donation from a Guest/Donor (no community login).
     *              Upserts a Contact by email/phone, then creates an Opportunity
     *              using the same pattern as DonorController.saveDonorAndReceipt().
     * @param  request Wrapper containing donor details and donation amount.
     * @return         'success' on success, or a descriptive error message string.
     */
    @AuraEnabled
    public static String submitGuestDonation(DonationRequest request) {
        try {
            // ── Validate inputs ───────────────────────────────────────────────
            if (String.isBlank(request.donorName)) {
                return 'Donor name is required.';
            }
            if (String.isBlank(request.email)) {
                return 'Email address is required.';
            }
            if (String.isBlank(request.amount)) {
                return 'Donation amount is required.';
            }

            Decimal donationAmount;
            try {
                donationAmount = Decimal.valueOf(request.amount);
            } catch (Exception parseEx) {
                return 'Invalid donation amount: ' + parseEx.getMessage();
            }
            if (donationAmount < 1) {
                return 'Donation amount must be at least 1.';
            }

            // ── Step 1: Upsert Contact by Email or Phone ──────────────────────
            Contact con;
            List<Contact> existing = [
                SELECT Id, LastName, Email, Phone
                FROM   Contact
                WHERE  Email = :request.email
                   OR  Phone = :request.phone
                LIMIT  1
            ];

            if (!existing.isEmpty()) {
                con = existing[0];
                con.LastName = request.donorName;
                con.Phone    = request.phone;
                Database.update(con, false, AccessLevel.SYSTEM_MODE);
            } else {
                con = new Contact(
                    LastName = request.donorName,
                    Email    = request.email,
                    Phone    = request.phone
                );
                Database.insert(con, false, AccessLevel.SYSTEM_MODE);
            }

            // ── Step 2: Get default Account (needed for Opportunity) ──────────
            // Uses the auto-created account linked to the contact, or
            // finds any account with the same name as the donor.
            Id accountId;
            List<Account> accs = [
                SELECT Id
                FROM   Account
                WHERE  Name = :request.donorName
                LIMIT  1
            ];
            if (!accs.isEmpty()) {
                accountId = accs[0].Id;
            } else {
                Account acc = new Account(Name = request.donorName);
                Database.insert(acc, false, AccessLevel.SYSTEM_MODE);
                accountId = acc.Id;
            }

            // ── Step 3: Create Opportunity (Donation record) ──────────────────
            Opportunity opp = new Opportunity(
                Name             = request.donorName,
                AccountId        = accountId,
                Amount           = donationAmount,
                CloseDate        = Date.today(),
                StageName        = 'Qualification',
                Description      = request.message,
                Payment_Method__c = request.paymentMethod
            );
            Database.insert(opp, false, AccessLevel.SYSTEM_MODE);

            return 'success';

        } catch (Exception e) {
            return e.getMessage();
        }
    }
}