import { z } from 'zod';

export const picklehubRoleSchema = z.enum([
  'guest',
  'player',
  'organizer',
  'platform_operator',
]);
export type PicklehubRole = z.infer<typeof picklehubRoleSchema>;

export const socialProviderSchema = z.enum(['apple', 'google', 'kakao']);
export type SocialProvider = z.infer<typeof socialProviderSchema>;

export const tournamentStatusSchema = z.enum([
  'draft',
  'published',
  'registration_open',
  'registration_closed',
  'in_progress',
  'completed',
  'cancelled',
]);
export type TournamentStatus = z.infer<typeof tournamentStatusSchema>;

export const registrationStatusSchema = z.enum([
  'draft',
  'submitted',
  'confirmed',
  'waitlisted',
  'cancel_requested',
  'cancelled',
  'rejected',
]);
export type RegistrationStatus = z.infer<typeof registrationStatusSchema>;

export const paymentStatusSchema = z.enum([
  'not_required',
  'payment_pending',
  'paid',
  'refund_requested',
  'refund_approved',
  'refunded',
  'payment_failed',
]);
export type PaymentStatus = z.infer<typeof paymentStatusSchema>;

export const matchResultStatusSchema = z.enum([
  'not_started',
  'reported',
  'disputed',
  'confirmed',
]);
export type MatchResultStatus = z.infer<typeof matchResultStatusSchema>;

export const inquiryStatusSchema = z.enum(['open', 'answered', 'closed']);
export type InquiryStatus = z.infer<typeof inquiryStatusSchema>;

export const idSchema = z.string().min(1);
export const isoDateTimeSchema = z.string().datetime({ offset: true });

export const userProfileSchema = z.object({
  id: idSchema,
  role: picklehubRoleSchema,
  socialProvider: socialProviderSchema,
  socialSubject: z.string().min(1),
  displayName: z.string().min(1),
  duprId: z.string().min(1),
  createdAt: isoDateTimeSchema,
  updatedAt: isoDateTimeSchema,
});
export type UserProfile = z.infer<typeof userProfileSchema>;

export const tournamentSummarySchema = z.object({
  id: idSchema,
  ownerOrganizerId: idSchema,
  title: z.string().min(1),
  venueName: z.string().min(1),
  startsAt: isoDateTimeSchema,
  endsAt: isoDateTimeSchema.optional(),
  status: tournamentStatusSchema,
  registrationOpensAt: isoDateTimeSchema,
  registrationClosesAt: isoDateTimeSchema,
  entryFeeKrw: z.number().int().nonnegative(),
  capacityTeams: z.number().int().positive(),
  confirmedTeams: z.number().int().nonnegative(),
  waitlistedTeams: z.number().int().nonnegative(),
});
export type TournamentSummary = z.infer<typeof tournamentSummarySchema>;

export const doublesPartnerSchema = z.object({
  userId: idSchema.optional(),
  displayName: z.string().min(1),
  duprId: z.string().min(1),
});
export type DoublesPartner = z.infer<typeof doublesPartnerSchema>;

export const registrationSchema = z.object({
  id: idSchema,
  tournamentId: idSchema,
  applicantUserId: idSchema,
  partner: doublesPartnerSchema,
  status: registrationStatusSchema,
  paymentStatus: paymentStatusSchema,
  submittedAt: isoDateTimeSchema,
  confirmedAt: isoDateTimeSchema.optional(),
  cancelledAt: isoDateTimeSchema.optional(),
});
export type Registration = z.infer<typeof registrationSchema>;

export const createRegistrationRequestSchema = z.object({
  tournamentId: idSchema,
  partner: doublesPartnerSchema,
});
export type CreateRegistrationRequest = z.infer<typeof createRegistrationRequestSchema>;

export const organizerRefundRequestSchema = z.object({
  registrationId: idSchema,
  reason: z.string().min(1),
});
export type OrganizerRefundRequest = z.infer<typeof organizerRefundRequestSchema>;

export const operatorRefundExecutionRequestSchema = z.object({
  refundRequestId: idSchema,
  externalRefundReference: z.string().min(1).optional(),
  note: z.string().min(1).optional(),
});
export type OperatorRefundExecutionRequest = z.infer<typeof operatorRefundExecutionRequestSchema>;

export const settlementStatusSchema = z.enum([
  'not_ready',
  'ready_for_operator_review',
  'settled',
  'blocked',
]);
export type SettlementStatus = z.infer<typeof settlementStatusSchema>;

export const settlementSummarySchema = z.object({
  tournamentId: idSchema,
  grossAmountKrw: z.number().int().nonnegative(),
  refundedAmountKrw: z.number().int().nonnegative(),
  platformFeeKrw: z.number().int().nonnegative(),
  payableAmountKrw: z.number().int().nonnegative(),
  status: settlementStatusSchema,
});
export type SettlementSummary = z.infer<typeof settlementSummarySchema>;

export const matchScoreSchema = z.object({
  teamAScore: z.number().int().nonnegative(),
  teamBScore: z.number().int().nonnegative(),
});
export type MatchScore = z.infer<typeof matchScoreSchema>;

export const matchResultSchema = z.object({
  id: idSchema,
  tournamentId: idSchema,
  roundLabel: z.string().min(1),
  teamARegistrationId: idSchema,
  teamBRegistrationId: idSchema,
  scores: z.array(matchScoreSchema).min(1),
  winnerRegistrationId: idSchema.optional(),
  status: matchResultStatusSchema,
  reportedByUserId: idSchema.optional(),
  confirmedByUserId: idSchema.optional(),
  reportedAt: isoDateTimeSchema.optional(),
  confirmedAt: isoDateTimeSchema.optional(),
});
export type MatchResult = z.infer<typeof matchResultSchema>;

export const reportMatchResultRequestSchema = z.object({
  scores: z.array(matchScoreSchema).min(1),
  winnerRegistrationId: idSchema,
});
export type ReportMatchResultRequest = z.infer<typeof reportMatchResultRequestSchema>;

export const inquirySchema = z.object({
  id: idSchema,
  userId: idSchema,
  tournamentId: idSchema.optional(),
  subject: z.string().min(1),
  message: z.string().min(1),
  status: inquiryStatusSchema,
  createdAt: isoDateTimeSchema,
  answeredAt: isoDateTimeSchema.optional(),
});
export type Inquiry = z.infer<typeof inquirySchema>;

export const createInquiryRequestSchema = z.object({
  tournamentId: idSchema.optional(),
  subject: z.string().min(1),
  message: z.string().min(1),
});
export type CreateInquiryRequest = z.infer<typeof createInquiryRequestSchema>;

export const auditEventSchema = z.object({
  id: idSchema,
  actorUserId: idSchema,
  actorRole: picklehubRoleSchema,
  action: z.string().min(1),
  entityType: z.enum([
    'user',
    'tournament',
    'registration',
    'payment',
    'refund',
    'settlement',
    'match_result',
    'inquiry',
  ]),
  entityId: idSchema,
  reason: z.string().min(1).optional(),
  createdAt: isoDateTimeSchema,
});
export type AuditEvent = z.infer<typeof auditEventSchema>;
