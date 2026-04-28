import { LightningElement, api, wire } from 'lwc';
import getLatestEnrollmentScore from
    '@salesforce/apex/enrollmentScoreController.getLatestEnrollmentScore';

export default class EnrollmentScoreCard extends LightningElement {
    @api recordId;
    scoreData;

    @wire(getLatestEnrollmentScore, { contactId: '$recordId' })
    wiredScore({ error, data }) {
        if (data) {
            this.scoreData = data;
        } else if (error) {
            this.scoreData = null;
        }
    }

    get badgeClass() {
        if (!this.scoreData) return '';

        switch (this.scoreData.priority) {
            case 'Hot':
                return 'badge hot';
            case 'Warm':
                return 'badge warm';
            default:
                return 'badge cold';
        }
    }
}