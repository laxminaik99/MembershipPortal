import { LightningElement, track } from 'lwc';

export default class LatestDonationPopup extends LightningElement {

    @track showPopup = false;

    donorName;
    amount;

    connectedCallback() {

        const currentPath =
            window.location.pathname;

        console.log('Current Path =>', currentPath);

        // Prevent popup on donate page
        if (currentPath.includes('/donate')) {
            return;
        }

        const donationData =
            localStorage.getItem(
                'latestDonation'
            );

        console.log(
            'Donation Data =>',
            donationData
        );

        if (donationData) {

            const data =
                JSON.parse(donationData);

            this.donorName =
                data.donorName;

            this.amount =
                data.amount;

            this.showPopup = true;

            setTimeout(() => {

                this.showPopup = false;

                localStorage.removeItem(
                    'latestDonation'
                );

            }, 10000);
        }
    }
}