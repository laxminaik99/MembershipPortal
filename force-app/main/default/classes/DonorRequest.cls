/**
 * @description Wrapper class to transfer Donor form data from LWC to Apex
 */
public class DonorRequest {
    
    /** @description Donor full name */
    @AuraEnabled public String donorName {get;set;}
    
    /** @description ID card type */
    @AuraEnabled public String idCardType {get;set;}
    
    /** @description ID card number */
    @AuraEnabled public String idCardNumber {get;set;}
    
    /** @description Email address */
    @AuraEnabled public String email {get;set;}
    
    /** @description Phone number */
    @AuraEnabled public String phone {get;set;}
    
    /** @description Mailing address */
    @AuraEnabled public String address {get;set;}
    
    /** @description Opportunity name */
    @AuraEnabled public String opportunityName {get;set;}
    
    /** @description Account Id for Opportunity */
    @AuraEnabled public Id accountId {get;set;}
    
    /** @description Donation amount */
    @AuraEnabled public Decimal donationAmount {get;set;}
    
    /** @description Opportunity close date */
    @AuraEnabled public Date closeDate {get;set;}
    
    /** @description Stage name */
    @AuraEnabled public String stage {get;set;}
    
    /** @description Probability percentage */
    @AuraEnabled public Decimal probability {get;set;}
    
    /** @description Description notes */
    @AuraEnabled public String description {get;set;}
    
    /** @description Payment method selected */
    @AuraEnabled public String paymentMethod {get;set;}
    
    /** @description Razorpay reference Id */
    @AuraEnabled public String razorpayRef {get;set;}
    
    /** @description Receipt sent flag */
    @AuraEnabled public Boolean receiptSent {get;set;}
}