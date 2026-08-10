export type ConsoleScreenId =
  | 'tournament-information'
  | 'settings'
  | 'events-divisions'
  | 'approval'
  | 'participants'
  | 'payment-refund';

export type ConsoleScreenState = 'default' | 'loading' | 'empty' | 'error' | 'permission-denied';
export type ConsoleRole = 'operator' | 'viewer' | 'finance' | 'unauthorized';

export type ConsoleAuditEvent = {
  auditId: string;
  actorId: string;
  reason: string;
  createdAt: string;
};

export type ConsoleScreenDefinition = {
  id: ConsoleScreenId;
  title: string;
  route: string;
  summary: string;
  privilegedAction: string;
  records: readonly string[];
};

export const consoleScreens: readonly ConsoleScreenDefinition[] = [
  {
    id: 'tournament-information',
    title: 'Tournament information',
    route: '/tournament-information',
    summary: '대회명, 일정, 장소, 주최자와 공개 안내 문구를 검수합니다.',
    privilegedAction: '대회 기본 정보 저장',
    records: ['2026 Seoul Open', 'Jamwon Pickleball Park', 'Organizer: Hong Seungpyo'],
  },
  {
    id: 'settings',
    title: 'Tournament settings',
    route: '/settings',
    summary: '접수 기간, 참가비, 노출 상태, 운영 플래그를 fixture로 점검합니다.',
    privilegedAction: '운영 설정 저장',
    records: ['Registration closes 2026-08-20', 'Visibility: dev preview', 'Refund policy: full-only'],
  },
  {
    id: 'events-divisions',
    title: 'Events/divisions',
    route: '/events-divisions',
    summary: '종목, 부, 정원, 대진 준비 상태를 mock 레코드로 검토합니다.',
    privilegedAction: '종목/부 편성 저장',
    records: ['Mixed doubles 3.5', 'Women doubles open', 'Men singles open'],
  },
  {
    id: 'approval',
    title: 'Approval',
    route: '/approval',
    summary: '참가 신청 승인 대기열과 사유 입력을 H1 권한 아래에서 확인합니다.',
    privilegedAction: '참가 신청 승인',
    records: ['APP-101 awaiting DUPR check', 'APP-102 waiting payment mock', 'APP-103 needs operator note'],
  },
  {
    id: 'participants',
    title: 'Participants',
    route: '/participants',
    summary: '참가자 명단, 연락 상태, 팀 매칭 상태를 dev fixture로 확인합니다.',
    privilegedAction: '참가자 상태 변경',
    records: ['Kim A / paid mock', 'Lee B / pending approval', 'Park C / waitlist'],
  },
  {
    id: 'payment-refund',
    title: 'Payment/refund',
    route: '/payment-refund',
    summary: '결제/환불 mock 레코드와 full-only 환불 검토 흐름만 표시합니다.',
    privilegedAction: 'mock 환불 검토 기록',
    records: ['PAY-9001 card mock paid', 'REF-3001 full refund requested', 'PAY-9002 KakaoPay mock pending'],
  },
] as const;

export const consoleAuditTrail: readonly ConsoleAuditEvent[] = [
  { auditId: 'audit-console-001', actorId: 'operator-hong', reason: 'Lane A mock review', createdAt: '2026-08-09T09:00:00.000Z' },
  { auditId: 'audit-console-002', actorId: 'operator-hong', reason: 'H1 permission proof', createdAt: '2026-08-09T09:05:00.000Z' },
] as const;

export function canUsePrivilegedConsoleAction(role: ConsoleRole) {
  return role === 'operator' || role === 'finance';
}

export function getConsoleScreen(id: ConsoleScreenId) {
  return consoleScreens.find((screen) => screen.id === id) ?? consoleScreens[0];
}
