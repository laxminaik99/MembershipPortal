
import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { CurrentPageReference } from 'lightning/navigation';
import PAYMENT_LINK_FIELD from '@salesforce/schema/Opportunity.Razorpay_Ref__c';
import AMOUNT_FIELD from '@salesforce/schema/Opportunity.Amount';
 
export default class PaymentButton extends LightningElement {
 
    @api recordId;
    @track _effectiveRecordId;  // ✅ tracked property instead of getter
 
    @wire(CurrentPageReference)
    pageRef(ref) {
        if (ref && ref.attributes && ref.attributes.recordId) {
            this._effectiveRecordId = ref.attributes.recordId;
        } else if (this.recordId) {
            this._effectiveRecordId = this.recordId;  // ✅ fallback to api prop
        }
    }
 
    // ✅ Set effectiveRecordId when component loads on record page
    connectedCallback() {
        if (this.recordId) {
            this._effectiveRecordId = this.recordId;
        }
    }
 
    @wire(getRecord, { recordId: '$_effectiveRecordId', fields: [PAYMENT_LINK_FIELD, AMOUNT_FIELD] })
    record;
 
    get paymentLink() {
        if (!this.record || !this.record.data) return null;
        return getFieldValue(this.record.data, PAYMENT_LINK_FIELD);
    }
 
    // ✅ Show dynamic amount on button
    get amount() {
        if (!this.record || !this.record.data) return null;
        return getFieldValue(this.record.data, AMOUNT_FIELD);
    }
 
    openPaymentPage() {
        if (this.paymentLink) {
            window.open(this.paymentLink, '_blank');
        }
    }
}
 