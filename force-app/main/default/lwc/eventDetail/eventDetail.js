
import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getActiveEvents from '@salesforce/apex/EventDetailController.getActiveEvents'; // <-- ADD THIS
import { NavigationMixin } from 'lightning/navigation'; 

export default class EventDetail extends NavigationMixin(LightningElement) {
    @api isMember;
    @api memberId; 
    @track events = []; // This stays empty unless you load data
    @track showFlowModal = false;
    @track selectedEventId;
    @api recordId;
    @api varEventId;
    @track showFlow = false;

   @wire(getActiveEvents)
wiredEvents({ error, data }) {
    console.log('=== WIRE FIRED ===');
    if (data) {
        this.events = data;
        console.log('Events loaded:', data.length);
    } else if (error) {
        // ADD THIS TO SEE FULL ERROR
        console.error('Error loading events:', JSON.stringify(error));
        console.error('Error body:', error.body);
        console.error('Error message:', error.body?.message);
        this.showToast('Error', error.body?.message || 'Could not load events', 'error');
        this.events = [];
    }
}
    get hasEvents() {
        console.log('hasEvents check:', this.events, this.events?.length); // DEBUG
        return this.events && this.events.length > 0;
    }

    get noEvents() {
        return !this.hasEvents;
    }

    get flowInputVariables() {
        return [
            {
                name: 'recordId',
                type: 'String',
                value: this.selectedEventId
            }
        ];
    }

    handleRegister(event) {
        this.selectedEventId = event.target.dataset.id;
        this.showFlowModal = true;
    }

    closeFlowModal() {
        this.showFlowModal = false;
        this.selectedEventId = null;
    }
    // This getter runs every time selectedEventId changes
    get flowInputVariables() {
        return [
            {
                name: 'varEventId', // Must match Flow input variable API name exactly
                type: 'String',
                value: this.selectedEventId // Dynamic value from button click
            }
        ];
    }
     handleDonate() {
    this[NavigationMixin.Navigate]({
        type: 'standard__webPage',  
        attributes: {
            url: '/donate'  
            },
            state: {
                eventId: this.eventId || this.recordId // Optional: pass eventId to Donate page
            }
        });
    }

    handleFlowStatusChange(event) {
        if (event.detail.status === 'FINISHED') {
            this.showFlowModal = false;
            this.showToast('Success', 'Registration completed!', 'success');
            // TODO: Refresh events after registration
            return refreshApex(this.wiredEventsResult);
        } else if (event.detail.status === 'ERROR') {
            this.showToast('Error', 'Something went wrong', 'error');
        }
    }



    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}