public without sharing class EventDetailController {

    /**
     * Get all active events
     */
    @AuraEnabled(cacheable=true)
    public static List<Event_Custom__c> getActiveEvents() {

        return [
            SELECT
                Id,
                Name,
                Event_Date__c,
                Description__c,
                Event_Id__c,
                Venue__c,
                Event_Status__c,
                Registration_Count__c,
                Capacity__c
            FROM Event_Custom__c
            WHERE Event_Status__c = 'Active' AND Event_Date__c >= TODAY
            ORDER BY Event_Date__c ASC
        ];
    }

    /**
     * Check current user role
     */
    @AuraEnabled(cacheable=true)
    public static String checkUserRole() {

        try {

            User currentUser = [
                SELECT Id, Profile.Name
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];

            String profileName = currentUser.Profile.Name;

            if (profileName != null &&
                profileName.toLowerCase().contains('member')) {

                return 'Member';
            }

            if (profileName != null &&
                profileName.toLowerCase().contains('donor')) {

                return 'Donor';
            }

            return 'Member';

        } catch (Exception e) {

            return 'Member';
        }
    }

    /**
     * Register for event
     */
    @AuraEnabled
    public static String registerForEvent(Id eventId) {

        try {

            if (eventId == null) {
                return 'Event Id is required.';
            }

            User currentUser = [
                SELECT Id, Phone
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];

            if (String.isBlank(currentUser.Phone)) {
                return 'Phone number missing on profile.';
            }

            List<Event_Registration__c> existing = [
                SELECT Id
                FROM Event_Registration__c
                WHERE Event_Custom__c = :eventId
                AND Phone__c = :currentUser.Phone
                LIMIT 1
            ];

            if (!existing.isEmpty()) {
                return 'Already registered.';
            }

            Event_Registration__c reg = new Event_Registration__c(
                Event_Custom__c = eventId,
                Status_c__c = 'Registered',
                Phone__c = currentUser.Phone
            );

            insert reg;

            return 'success';

        } catch (Exception e) {

            return e.getMessage();
        }
    }

    
}