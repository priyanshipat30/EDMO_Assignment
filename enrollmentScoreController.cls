public with sharing class enrollmentScoreController {

    @AuraEnabled(cacheable=true)
    public static EnrollmentScoreDTO getLatestEnrollmentScore(Id contactId) {

        if (contactId == null) {
            return null;
        }

        Enrollment_Score__c latestScore;

        try {
            latestScore = [
                SELECT Score__c,
                       Recommended_Action__c,
                       Source_System__c,
                       Scored_At__c
                FROM Enrollment_Score__c
                WHERE Contact__c = :contactId
                ORDER BY Scored_At__c DESC
                LIMIT 1];
        } catch (Exception e) {
            // No record or FLS violation
            return null;
        }

        EnrollmentScoreDTO dto = new EnrollmentScoreDTO();
        dto.score = latestScore.Score__c;
        dto.recommendedAction = latestScore.Recommended_Action__c;
        dto.sourceSystem = latestScore.Source_System__c;
        dto.scoredAt = latestScore.Scored_At__c;
        dto.priority = derivePriority(latestScore.Score__c);

        return dto;
    }

    // Priority logic
    private static String derivePriority(Decimal score) {
        if (score >= 75) return 'Hot';
        if (score >= 40) return 'Warm';
        return 'Cold';
    }

    public class EnrollmentScoreDTO {
        @AuraEnabled public Decimal score;
        @AuraEnabled public String recommendedAction;
        @AuraEnabled public String sourceSystem;
        @AuraEnabled public Datetime scoredAt;
        @AuraEnabled public String priority;
    }
}