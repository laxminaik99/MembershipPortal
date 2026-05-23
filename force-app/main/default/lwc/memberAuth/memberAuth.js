import { LightningElement, track } from 'lwc';
import registerMember  from '@salesforce/apex/MemberAuthController.registerMember';
import loginMember     from '@salesforce/apex/MemberAuthController.loginMember';
import forgotPassword  from '@salesforce/apex/MemberAuthController.forgotPassword';
import resetPassword   from '@salesforce/apex/MemberAuthController.resetPassword';
import getEvents       from '@salesforce/apex/MemberAuthController.getEvents';
import getPaymentLink  from '@salesforce/apex/MemberAuthController.getPaymentLink';

// Max attempts × interval = total wait time (10 × 3 s = 30 s)
const POLL_MAX      = 10;
const POLL_INTERVAL = 3000;

export default class MemberAuth extends LightningElement {

    /* ── State ─────────────────────────────────────────── */
    @track mode        = 'login';   // login | register | forgot | reset | payment
    @track isLoggedIn  = false;
    @track isLoading   = false;
    @track showPwd     = false;
    @track alertMessage = '';
    @track alertType    = '';
    toastTimeout;

    // Login fields
    @track loginEmail    = '';
    @track loginPassword = '';

    // Register fields
    @track regName        = '';
    @track regPhone       = '';
    @track regEmail       = '';
    @track regIdCardType  = '';
    @track regIdCardNumber = '';
    @track regAddress     = '';
    @track regPassword    = '';
    @track regConfirm     = '';

    // Forgot / Reset fields
    @track forgotEmail          = '';
    @track resetToken           = '';
    @track resetNewPassword     = '';
    @track resetConfirmPassword = '';

    // Payment step
    @track membershipId        = null;
    @track paymentLink         = null;
    @track paymentLinkLoading  = true;
    pollCount   = 0;
    pollTimerId = null;

    @track memberInfo = {};
    @track eventList  = [];

    /* ── Dropdown Options ─────────────────────────────── */
    get idCardTypeOptions() {
        return [
            { label: 'Aadhaar',          value: 'Aadhaar' },
            { label: 'Driving Licence',  value: 'DrivingLicence' }
        ];
    }

    /* ── Computed Modes ───────────────────────────────── */
    get isLoginMode()    { return this.mode === 'login'    && !this.isLoggedIn; }
    get isRegisterMode() { return this.mode === 'register' && !this.isLoggedIn; }
    get isForgotMode()   { return this.mode === 'forgot'   && !this.isLoggedIn; }
    get isResetMode()    { return this.mode === 'reset'    && !this.isLoggedIn; }
    get isPaymentMode()  { return this.mode === 'payment'  && !this.isLoggedIn; }

    get loginTabClass()    { return this.isLoginMode    ? 'tab-btn tab-active' : 'tab-btn'; }
    get registerTabClass() { return this.isRegisterMode ? 'tab-btn tab-active' : 'tab-btn'; }

    get tabSlideStyle() {
        return this.isLoginMode ? 'transform:translateX(0%)' : 'transform:translateX(100%)';
    }

    get pwdType()    { return this.showPwd ? 'text' : 'password'; }
    get alertClass() { return 'alert-box alert-' + this.alertType; }
    get alertIcon()  { return this.alertType === 'success' ? '✓' : '✕'; }

    get hasEvents() { return this.eventList && this.eventList.length > 0; }
    get noEvents()  { return !this.hasEvents; }

    get strengthLevel() {
        const p = this.regPassword;
        if (!p) return 0;
        let s = 0;
        if (p.length >= 6)            s++;
        if (p.length >= 10)           s++;
        if (/[A-Z]/.test(p))          s++;
        if (/[0-9]/.test(p))          s++;
        if (/[^A-Za-z0-9]/.test(p))   s++;
        return s;
    }

    get strengthLabel() {
        return ['', 'Weak', 'Fair', 'Good', 'Strong', 'Very Strong'][this.strengthLevel] || '';
    }

    get strengthStyle() {
        const w = ['0%','20%','40%','60%','80%','100%'];
        const c = ['#e53e3e','#e53e3e','#d69e2e','#38a169','#2D7D6F','#1a5c52'];
        const l = this.strengthLevel;
        return `width:${w[l]};background:${c[l]};transition:width 0.4s,background 0.4s`;
    }

    get memberInitials() {
        const name = this.memberInfo.memberName || '';
        return name.split(' ').map(n => n[0]).join('').toUpperCase().substring(0, 2);
    }

    /* ── Lifecycle ───────────────────────────────────── */
    async connectedCallback() {
        const urlParams = new URLSearchParams(window.location.search);
        const token = urlParams.get('token');
        if (token) {
            this.mode       = 'reset';
            this.resetToken = token;
        }

        try {
            const events    = await getEvents();
            this.eventList  = events || [];
        } catch (err) {
            console.error('getEvents error =>', err);
            this.eventList = [];
        }
    }

    disconnectedCallback() {
        this.clearAlert();
        this.stopPolling();
    }

    /* ── Tab Switch ──────────────────────────────────── */
    showLogin()    { this.mode = 'login';    this.clearAlert(); this.stopPolling(); }
    showRegister() { this.mode = 'register'; this.clearAlert(); this.stopPolling(); }
    showForgot()   { this.mode = 'forgot';   this.clearAlert(); }
    togglePwd()    { this.showPwd = !this.showPwd; }

    /* ── Field Handlers ──────────────────────────────── */
    handleLoginEmail(e)         { this.loginEmail         = e.target.value; }
    handleLoginPassword(e)      { this.loginPassword      = e.target.value; }
    handleRegName(e)            { this.regName            = e.target.value; }
    handleRegPhone(e)           { this.regPhone           = e.target.value; }
    handleRegEmail(e)           { this.regEmail           = e.target.value; }
    handleRegIdCardType(e)      { this.regIdCardType       = e.detail.value; }
    handleRegIdCardNumber(e)    { this.regIdCardNumber     = e.target.value; }
    handleRegAddress(e)         { this.regAddress         = e.target.value; }
    handleRegPassword(e)        { this.regPassword        = e.target.value; }
    handleRegConfirm(e)         { this.regConfirm         = e.target.value; }
    handleForgotEmail(e)        { this.forgotEmail        = e.target.value; }
    handleResetToken(e)         { this.resetToken         = e.target.value; }
    handleResetNewPassword(e)   { this.resetNewPassword   = e.target.value; }
    handleResetConfirmPassword(e){ this.resetConfirmPassword = e.target.value; }

    /* ── LOGIN ───────────────────────────────────────── */
    async handleLogin() {
        this.clearAlert();
        if (!this.loginEmail.trim() || !this.loginPassword.trim()) {
            this.showAlert('Please enter your email and password.', 'error'); return;
        }
        if (!this.isValidEmail(this.loginEmail)) {
            this.showAlert('Please enter a valid email address.', 'error'); return;
        }
        this.isLoading = true;
        try {
            const result = await loginMember({
                email:    this.loginEmail.trim(),
                password: this.loginPassword
            });
            if (result.success) {
                this.memberInfo  = result;
                this.isLoggedIn  = true;
                this.loginEmail  = '';
                this.loginPassword = '';
                const events     = await getEvents();
                this.eventList   = events || [];
            } else {
                this.showAlert(result.message, 'error');
            }
        } catch (err) {
            console.error('Login Error:', JSON.stringify(err));
            this.showAlert(err.body?.message || 'Something went wrong. Please try again.', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /* ── REGISTER ────────────────────────────────────── */
    async handleRegister() {
        this.clearAlert();

        // ── Validation ──
        if (!this.regName.trim())  { this.showAlert('Full name is required.', 'error'); return; }
        if (!this.regEmail.trim()) { this.showAlert('Email is required.', 'error'); return; }
        if (!this.isValidEmail(this.regEmail)) {
            this.showAlert('Please enter a valid email address.', 'error'); return;
        }
        if (!this.regPhone.trim()) { this.showAlert('Phone number is required.', 'error'); return; }
        if (!/^[0-9]{10}$/.test(this.regPhone)) {
            this.showAlert('Phone must be 10 digits.', 'error'); return;
        }
        if (!this.regIdCardType)   { this.showAlert('Please select ID Card Type.', 'error'); return; }
        if (!this.regIdCardNumber.trim()) {
            this.showAlert('ID Card Number is required.', 'error'); return;
        }
        if (this.regIdCardType === 'Aadhaar' && !/^[0-9]{12}$/.test(this.regIdCardNumber)) {
            this.showAlert('Aadhaar must be 12 digits.', 'error'); return;
        }
        if (this.regIdCardType === 'DrivingLicence' && !/^[A-Z]{2}[0-9]{13}$/.test(this.regIdCardNumber)) {
            this.showAlert('Driving Licence: 2 letters + 13 digits. Ex: TN0120110012345', 'error'); return;
        }
        if (!this.regPassword) { this.showAlert('Password is required.', 'error'); return; }
        const passwordPattern = /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$/;
        if (!passwordPattern.test(this.regPassword)) {
            this.showAlert('Password: 8+ chars with upper, lower, number, special.', 'error'); return;
        }
        if (this.regPassword !== this.regConfirm) {
            this.showAlert('Passwords do not match.', 'error'); return;
        }

        this.isLoading = true;
        try {
            const memberData = {
                memberName:    this.regName.trim(),
                email:         this.regEmail.trim(),
                phone:         this.regPhone.trim(),
                password:      this.regPassword,
                idCardNumber:  this.regIdCardNumber.trim(),
                idCardType:    this.regIdCardType,
                address:       this.regAddress.trim()
            };

            const result = await registerMember({ memberData: JSON.stringify(memberData) });

            if (result.success) {
                // ── Move to payment step ──
                this.membershipId       = result.membershipId;
                this.paymentLink        = null;
                this.paymentLinkLoading = true;
                this.pollCount          = 0;
                this.mode               = 'payment';
                this.showAlert('Registration successful! Please complete your payment.', 'success');
                this.resetRegFields();

                // Start polling for Razorpay link
                this.startPolling();
            } else {
                this.showAlert(result.message, 'error');
            }
        } catch (err) {
            console.error('Register Error =>', err);
            this.showAlert(err.body?.message || 'Registration failed.', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /* ── PAYMENT POLLING ─────────────────────────────── */
    startPolling() {
        this.stopPolling();
        this.pollTimerId = setInterval(() => this.pollForLink(), POLL_INTERVAL);
    }

    stopPolling() {
        if (this.pollTimerId) {
            clearInterval(this.pollTimerId);
            this.pollTimerId = null;
        }
    }

    async pollForLink() {
        this.pollCount++;
        try {
            const link = await getPaymentLink({ membershipId: this.membershipId });
            if (link) {
                this.paymentLink        = link;
                this.paymentLinkLoading = false;
                this.stopPolling();
                return;
            }
        } catch (err) {
            console.error('Poll error =>', err);
        }

        // Timed out — stop polling and show fallback message
        if (this.pollCount >= POLL_MAX) {
            this.paymentLinkLoading = false;
            this.paymentLink        = null;
            this.stopPolling();
        }
    }

    /* Open Razorpay payment URL in a new tab,
       show a 10-second success popup, then redirect to the site home page */
    openPaymentPage() {
        if (!this.paymentLink) return;

        // Open Razorpay in a new tab
        window.open(this.paymentLink, '_blank');

        // Stop polling — no longer needed
        this.stopPolling();

        // Show success popup for 10 seconds
        this.showTimedAlert(
            '✅ Payment initiated! Complete the payment in the new tab. ' +
            'Your membership will be activated once payment is confirmed.',
            'success',
            10000  // 10 seconds
        );

        // Redirect to home page after 10 seconds
        setTimeout(() => {
            this.clearAlert();
            // Navigate to the Experience Cloud site home page
            window.location.href = '/';
        }, 10000);
    }

    /* ── FORGOT PASSWORD ────────────────────────────── */
    async handleForgotPassword() {
        this.clearAlert();
        if (!this.forgotEmail.trim() || !this.isValidEmail(this.forgotEmail)) {
            this.showAlert('Enter a valid email.', 'error'); return;
        }
        this.isLoading = true;
        try {
            const result = await forgotPassword({ email: this.forgotEmail.trim() });
            this.showAlert(result.message, result.success ? 'success' : 'error');
            if (result.success) {
                this.mode = 'reset';
            }
        } catch (err) {
            this.showAlert('Something went wrong.', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /* ── RESET PASSWORD ─────────────────────────────── */
    async handleResetPassword() {
        this.clearAlert();

        if (!this.forgotEmail.trim()) {
            this.showAlert('Email is required.', 'error'); return;
        }
        if (!this.resetNewPassword) {
            this.showAlert('Enter new password.', 'error'); return;
        }

        const passwordPattern = /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$/;
        if (!passwordPattern.test(this.resetNewPassword)) {
            this.showAlert('Password must contain upper, lower, number and special character.', 'error'); return;
        }
        if (this.resetNewPassword !== this.resetConfirmPassword) {
            this.showAlert('Passwords do not match.', 'error'); return;
        }

        this.isLoading = true;
        try {
            const result = await resetPassword({
                email:       this.forgotEmail.trim(),
                newPassword: this.resetNewPassword
            });
            if (result.success) {
                this.showAlert('Password updated successfully!', 'success');
                this.resetNewPassword     = '';
                this.resetConfirmPassword = '';
                this.forgotEmail          = '';
                setTimeout(() => { this.mode = 'login'; }, 2000);
            } else {
                this.showAlert(result.message, 'error');
            }
        } catch (err) {
            console.error('Reset Error =>', err);
            this.showAlert(err.body?.message || 'Reset failed.', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /* ── LOGOUT ──────────────────────────────────────── */
    handleLogout() {
        this.isLoggedIn = false;
        this.memberInfo = {};
        this.mode       = 'login';
        this.clearAlert();
    }

    /* ── Helpers ─────────────────────────────────────── */
    showAlert(msg, type) {
        this.clearAlert();
        this.alertMessage = msg;
        this.alertType    = type;
        this.toastTimeout = setTimeout(() => this.clearAlert(), 5000);
    }

    // Like showAlert but with a custom duration (ms)
    showTimedAlert(msg, type, durationMs) {
        this.clearAlert();
        this.alertMessage = msg;
        this.alertType    = type;
        this.toastTimeout = setTimeout(() => this.clearAlert(), durationMs);
    }

    clearAlert() {
        this.alertMessage = '';
        this.alertType    = '';
        if (this.toastTimeout) {
            clearTimeout(this.toastTimeout);
            this.toastTimeout = null;
        }
    }

    handleCloseToast() { this.clearAlert(); }

    isValidEmail(email) {
        return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
    }

    resetRegFields() {
        this.regName = ''; this.regPhone = ''; this.regEmail = '';
        this.regIdCardType = ''; this.regIdCardNumber = ''; this.regAddress = '';
        this.regPassword = ''; this.regConfirm = '';
    }
}