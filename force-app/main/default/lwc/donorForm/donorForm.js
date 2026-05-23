import { LightningElement, track } from 'lwc';
import saveDonorAndReceipt from '@salesforce/apex/DonorController.saveDonorAndReceipt';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import NGO_MEMBERS_ID from '@salesforce/label/c.NGO_Members_Account_Id';
import getRazorpayLink from '@salesforce/apex/DonorController.getRazorpayLink';



export default class DonorForm extends LightningElement {

    @track donorName = '';
    @track idCardType = '';
    @track idCardNumber = '';
    @track email = '';
    @track phone = '';
    @track address = '';
    @track donationAmount = '';
    @track description = '';
    @track paymentMethod = '';
    @track isLoading = false;

    // ADD THESE TWO LINES - This fixes the error
    @track fieldErrors = {};
    @track fieldErrorMessages = {};

    accountId;
    closeDate;
    stage = 'Prospecting';
    probability = 100;

    idOptions = [
        { label: 'Aadhaar', value: 'Aadhaar' },
        { label: 'Driving Licence', value: 'Driving Licence' }
    ];

    paymentOptions = [
        { label: 'UPI', value: 'UPI' },
        { label: 'Credit Card', value: 'Credit Card' },
        { label: 'Debit Card', value: 'Debit Card' },
        { label: 'Net Banking', value: 'Net Banking' }
    ];

    get donorNameWrapperClass() {
        return this.fieldErrors.donorName? 'input-wrapper has-error' : 'input-wrapper';
    }
    get emailWrapperClass() {
        return this.fieldErrors.email? 'input-wrapper has-error' : 'input-wrapper';
    }
    get phoneWrapperClass() {
        return this.fieldErrors.phone? 'input-wrapper has-error' : 'input-wrapper';
    }
    get idCardTypeWrapperClass() {
        return this.fieldErrors.idCardType? 'input-wrapper has-error' : 'input-wrapper';
    }
    get idCardNumberWrapperClass() {
        return this.fieldErrors.idCardNumber? 'input-wrapper has-error' : 'input-wrapper';
    }
    get donationAmountWrapperClass() {
        return this.fieldErrors.donationAmount? 'input-wrapper has-error' : 'input-wrapper';
    }
    get paymentMethodWrapperClass() {
        return this.fieldErrors.paymentMethod? 'input-wrapper has-error' : 'input-wrapper';
    }
    get addressWrapperClass() {
        return this.fieldErrors.address? 'input-wrapper input-wrapper--textarea has-error' : 'input-wrapper input-wrapper--textarea';
    }
    get descriptionWrapperClass() {
        return this.fieldErrors.description? 'input-wrapper input-wrapper--textarea has-error' : 'input-wrapper input-wrapper--textarea';
    }

    connectedCallback() {
        this.closeDate = new Date().toISOString().slice(0, 10);
        this.accountId = NGO_MEMBERS_ID;
    }

//     connectedCallback() {

//     // Existing logic
//     this.closeDate =
//         new Date().toISOString().slice(0, 10);

//     this.accountId = NGO_MEMBERS_ID;

//     // =========================
//     // Razorpay Return Handling
//     // =========================

//     const params =
//         new URLSearchParams(window.location.search);

//     const paymentId =
//         params.get('paymentId');

//     const status =
//         params.get('status');

//     const oppId =
//         params.get('oppId');

//     const linkId =
//         params.get('linkId');

//     console.log('PAYMENT PARAMS');

//     console.log('paymentId =>', paymentId);
//     console.log('status =>', status);
//     console.log('oppId =>', oppId);
//     console.log('linkId =>', linkId);

//     // Success
//     if (paymentId && status === 'paid') {

//         console.log('PAYMENT SUCCESS');

//         this.showToast(
//             'Success',
//             'Donation payment completed successfully',
//             'success'
//         );

//         // Optional:
//         // clear form after successful payment
//         this.clearForm();

//         // Clean URL after reading params
//         window.history.replaceState(
//             {},
//             document.title,
//             window.location.pathname
//         );
//     }
// }
    handleChange(event) {
        const field = event.target.dataset.field;
        this[field] = event.target.value;

        if (this.fieldErrors[field]) {
            this.fieldErrors = {...this.fieldErrors, [field]: false };
            this.fieldErrorMessages = {...this.fieldErrorMessages, [field]: '' };
        }
    }

    handleBlur(event) {
        const field = event.target.dataset.field;
        this.validateField(field);
    }

    validateField(field) {
        let isValid = true;
        let message = '';

        // Required check
        if (['donorName', 'email', 'phone', 'donationAmount', 'paymentMethod'].includes(field) &&!this[field]) {
            isValid = false;
            message = 'Complete this field.';
        }

        // Custom validations
        if (field === 'email' && this.email) {
            isValid = /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(this.email);
            if (!isValid) message = 'Enter a valid email.';
        }
        if (field === 'phone' && this.phone) {
            isValid = /^[0-9]{10}$/.test(this.phone);
            if (!isValid) message = 'Phone must be 10 digits.';
        }
        if (field === 'donationAmount' && this.donationAmount) {
            if (parseFloat(this.donationAmount) < 500) {
                isValid = false;
                message = 'Minimum donation amount is ₹500';
            }
        }
        if (field === 'idCardNumber' && this.idCardNumber && this.idCardType) {
            if (this.idCardType === 'Aadhaar') {
                isValid = /^[0-9]{12}$/.test(this.idCardNumber);
                if (!isValid) message = 'Aadhaar must be 12 digits.';
            }
            if (this.idCardType === 'Driving Licence') {
                isValid = /^[A-Z]{2}[0-9]{13}$/.test(this.idCardNumber);
                if (!isValid) message = 'Driving Licence: 2 letters + 13 digits';
            }
        }

        this.fieldErrors = {...this.fieldErrors, [field]:!isValid };
        this.fieldErrorMessages = {...this.fieldErrorMessages, [field]: message };
        return isValid;
    }
    

    validateForm() {
        const fields = ['donorName', 'email', 'phone', 'donationAmount', 'paymentMethod', 'idCardNumber', 'idCardType', 'address', 'description'];
        let allValid = true;
        let errors = {};
        let messages = {};

        fields.forEach(field => {
            const fieldValid = this.validateField(field);
            errors[field] =!fieldValid;
            messages[field] = this.fieldErrorMessages[field];
            if (!fieldValid) allValid = false;
        });

        this.fieldErrors = errors;
        this.fieldErrorMessages = messages;

        if (!allValid) {
            this.showToast('Error', 'Please fix the errors in the form', 'error');
            return false;
        }

        if (!this.accountId) {
            this.showToast('Error', 'Account not configured', 'error');
            return false;
        }
        return true;
    }

    
    

 async handleSave() {
    console.log('HANDLE SAVE STARTED');
    
    if (!this.validateForm()) {
        console.log('Validation failed');
        return;
    }

    this.isLoading = true;
    this.waitingForLink = true;

    try {
        // Log the actual request object
        const req = this.buildRequest();
        console.log('BUILD REQUEST:', JSON.stringify(req));

        if (!req.donorName || !req.donationAmount || req.donationAmount < 500) {
            throw new Error('Name and minimum ₹500 required');
        }

        console.log('CALLING saveDonorAndReceipt');
        const result = await saveDonorAndReceipt({ request: req });
        console.log('SAVE RESULT:', JSON.stringify(result));

        if (!result.opportunityId) {
            throw new Error('No opportunityId returned from server');
        }

        const oppId = result.opportunityId;
        this.showToast('Success', 'Creating secure payment link...', 'info');

        // Poll for Razorpay link - @future can take up to 10 sec on Experience Cloud
        let razorpayLink = null;
        for (let i = 0; i < 15; i++) { // increased to 15 sec
            console.log(`Polling ${i + 1}/15 for Opp: ${oppId}`);
            await new Promise(r => setTimeout(r, 1000));
            
            try {
                razorpayLink = await getRazorpayLink({ oppId: oppId });
                console.log('Poll returned:', razorpayLink);
                if (razorpayLink && razorpayLink.startsWith('https://')) {
                    break;
                }
            } catch (e) {
                console.error('getRazorpayLink error:', e);
            }
        }

        if (razorpayLink) {
            this.showToast('Success', 'Redirecting to Razorpay...', 'success');
            localStorage.setItem('pendingDonationOppId', oppId);
            // Use location.href - more reliable than window.open on mobile
            setTimeout(() => {
                window.location.href = razorpayLink;
            }, 800);
        } else {
            this.showToast('Error', `Payment link not ready. Reference: ${oppId}. Please contact support.`, 'error');
            console.error('Razorpay link timeout for oppId:', oppId);
        }

    } catch (error) {
        console.error('HANDLE SAVE ERROR:', error);
        console.error('Error body:', JSON.stringify(error));
        const msg = error.body?.message || error.message || 'Failed to save donation';
        this.showToast('Error', msg, 'error');
    } finally {
        this.isLoading = false;
        this.waitingForLink = false;
    }
}

buildRequest() {
    return {
        donorName: this.donorName?.trim() || '',
        idCardType: this.idCardType || '',
        idCardNumber: this.idCardNumber?.trim() || '',
        email: this.email?.trim() || '',
        phone: this.phone?.trim() || '',
        address: this.address?.trim() || '',
        opportunityName:
            `Donation - ${this.donorName?.trim()} - ${new Date().toLocaleDateString('en-IN')}`,

        accountId: this.accountId || '',

        donationAmount:
            this.donationAmount
                ? parseFloat(this.donationAmount)
                : 0,

        closeDate:
            this.closeDate ||
            new Date().toISOString().slice(0, 10),

        // FIXED
        stage: 'Closed Won',

        probability: 100,

        description: this.description?.trim() || '',

        paymentMethod:
            this.paymentMethod || 'UPI',

        razorpayRef: '',

        receiptSent: false
    };
}
    showToast(title, message, variant) {

    this.dispatchEvent(
        new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        })
    );
}

    clearForm() {
        this.donorName = '';
        this.idCardType = '';
        this.idCardNumber = '';
        this.email = '';
        this.phone = '';
        this.address = '';
        this.donationAmount = '';
        this.description = '';
        this.paymentMethod = '';
        this.fieldErrors = {};
        this.fieldErrorMessages = {};
    }
}