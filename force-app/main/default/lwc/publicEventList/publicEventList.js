import { LightningElement, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

import getActiveEvents
    from '@salesforce/apex/PublicEventController.getActiveEvents';

export default class PublicEventList
    extends NavigationMixin(LightningElement) {

    // ── State ─────────────────────────────────────────────────────
    @track events = [];
    @track isLoading = true;
    @track hasError = false;

    // Register Flow
    @track showRegisterModal = false;
    @track selectedEventId = null;
    @track selectedEventName = '';
    @track selectedFlowInputVariables = [];

    // Toast
    @track showToast = false;
    @track toastMessage = '';
    @track toastType = 'success';

    // ── Wire: Active Events ───────────────────────────────────────
    @wire(getActiveEvents)
    wiredEvents({ error, data }) {

        this.isLoading = false;

        if (data) {

            this.hasError = false;

            this.events = data.map(evt => ({

                ...evt,

                formattedDate:
                    this.formatDate(evt.Event_Date__c),

                statusBadgeClass:
                    this.getBadgeClass(evt.Event_Status1__c)

            }));

        } else if (error) {

            this.hasError = true;

            console.error(
                'Error loading events:',
                error
            );
        }
    }

    // ── Computed Getters ──────────────────────────────────────────
    get hasEvents() {

        return !this.isLoading &&
               !this.hasError &&
               this.events.length > 0;
    }

    get hasNoEvents() {

        return !this.isLoading &&
               !this.hasError &&
               this.events.length === 0;
    }

    get toastClass() {

        return `pel-toast pel-toast-${this.toastType}`;
    }

    get toastIcon() {

        return this.toastType === 'success'
            ? 'utility:success'
            : 'utility:error';
    }

    // ── Helpers ───────────────────────────────────────────────────
    formatDate(dateStr) {

        if (!dateStr) {
            return '';
        }

        const d = new Date(dateStr);

        return d.toLocaleDateString('en-IN', {
            day: '2-digit',
            month: 'short',
            year: 'numeric',
            hour: '2-digit',
            minute: '2-digit'
        });
    }

    getBadgeClass(status) {

        if (!status) {
            return 'pel-badge pel-badge-default';
        }

        const s = status.toLowerCase();

        if (s === 'active' || s === 'open') {

            return 'pel-badge pel-badge-active';
        }

        if (s === 'upcoming' || s === 'planned') {

            return 'pel-badge pel-badge-upcoming';
        }

        return 'pel-badge pel-badge-default';
    }

    // ── Donate Navigation ────────────────────────────────────────
    handleDonate(event) {

        const eventId =
            event.currentTarget.dataset.id;

        const eventName =
            event.currentTarget.dataset.name;

        this[NavigationMixin.Navigate]({

            type: 'standard__webPage',

            attributes: {

                url:
                    '/donate' 
            }
        });
    }

    // ── Register Flow ────────────────────────────────────────────
    handleRegister(event) {

        this.selectedEventId =
            event.currentTarget.dataset.id;

        this.selectedEventName =
            event.currentTarget.dataset.name;

        this.selectedFlowInputVariables = [
            {
                name: 'varEventId',
                type: 'String',
                value: this.selectedEventId
            }
        ];

        this.showRegisterModal = true;
    }

    closeRegisterModal() {

        this.showRegisterModal = false;
    }

    handleFlowStatusChange(event) {

        if (event.detail.status === 'FINISHED') {

            this.closeRegisterModal();

            this.showToastMessage(
                `Successfully registered for "${this.selectedEventName}".`,
                'success'
            );
        }
    }

    // ── Toast ────────────────────────────────────────────────────
    showToastMessage(message, type = 'success') {

        this.toastMessage = message;
        this.toastType = type;
        this.showToast = true;

        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {

            this.showToast = false;

        }, 5000);
    }
}