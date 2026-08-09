import { router } from 'expo-router';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { adminDarkTokens } from '../admin/consoleTheme';
import {
  canUsePrivilegedConsoleAction,
  consoleAuditTrail,
  consoleScreens,
  getConsoleScreen,
  type ConsoleRole,
  type ConsoleScreenId,
  type ConsoleScreenState,
} from '../admin/mockConsoleData';

type ConsoleShellProps = {
  screenId?: ConsoleScreenId;
  state?: ConsoleScreenState;
  role?: ConsoleRole;
};

const stateCopy: Record<ConsoleScreenState, { title: string; body: string }> = {
  default: { title: 'Mock/dev records ready', body: 'Lane A fixture data is rendered locally without provider transport.' },
  loading: { title: 'Loading console records', body: '로컬 dev fixture를 불러오는 중입니다. 외부 API/provider 호출은 없습니다.' },
  empty: { title: 'No console records', body: '이 화면의 mock 레코드가 비어 있어도 권한과 레이아웃은 유지됩니다.' },
  error: { title: 'Safe console error', body: '오류 상태는 민감 정보 없이 표시되며 privileged action은 계속 H1 권한을 요구합니다.' },
  'permission-denied': { title: 'Permission denied', body: 'H1 RBAC fail-closed: 권한 없는 사용자는 privileged data/action을 볼 수 없습니다.' },
};

export function ConsoleShell({ screenId = 'tournament-information', state = 'default', role = 'operator' }: ConsoleShellProps) {
  const activeScreen = getConsoleScreen(screenId);
  const privileged = canUsePrivilegedConsoleAction(role) && state !== 'permission-denied';
  const displayRecords = state === 'default' ? activeScreen.records : [];
  const currentStateCopy = stateCopy[state];

  return (
    <ScrollView style={styles.root} contentContainerStyle={styles.content} testID="console-shell">
      <View style={styles.hero} testID="admin-dark-token-scope">
        <Text style={styles.eyebrow}>Happickle admin console</Text>
        <Text style={styles.title}>Lane A2 console six screens</Text>
        <Text style={styles.subtitle}>Exactly six admin routes. Mock/dev records only. H1 RBAC and immutable audit are fail-closed.</Text>
      </View>

      <View style={styles.nav} testID="console-six-screen-nav">
        {consoleScreens.map((screen) => (
          <Pressable
            accessibilityRole="button"
            accessibilityState={{ selected: screen.id === activeScreen.id }}
            key={screen.id}
            onPress={() => router.push(screen.route)}
            style={[styles.navButton, screen.id === activeScreen.id && styles.navButtonActive]}
            testID={`console-nav-${screen.id}`}
          >
            <Text style={styles.navButtonText}>{screen.title}</Text>
          </Pressable>
        ))}
      </View>

      <View style={styles.card} testID={`console-screen-${activeScreen.id}`}>
        <Text style={styles.cardKicker}>{activeScreen.route}</Text>
        <Text style={styles.cardTitle}>{activeScreen.title}</Text>
        <Text style={styles.body}>{activeScreen.summary}</Text>

        <View style={styles.statePanel} testID={`console-state-${state}`}>
          <Text style={styles.stateTitle}>{currentStateCopy.title}</Text>
          <Text style={styles.stateBody}>{currentStateCopy.body}</Text>
        </View>

        {displayRecords.length ? (
          <View testID="console-record-list">
            {displayRecords.map((record) => (
              <Text key={record} style={styles.record}>• {record}</Text>
            ))}
          </View>
        ) : (
          <Text style={styles.emptyCopy} testID="console-empty-records">No privileged record output for this state.</Text>
        )}

        <View style={styles.rbacPanel} testID="console-h1-rbac-panel">
          <Text style={styles.cardKicker}>H1 RBAC</Text>
          <Text style={styles.body}>Current role: {role}</Text>
          <Text style={privileged ? styles.allowed : styles.denied} testID="console-privileged-action-state">
            {privileged ? `Allowed: ${activeScreen.privilegedAction}` : 'Denied: privileged action is fail-closed'}
          </Text>
        </View>
      </View>

      <View style={styles.auditCard} testID="console-immutable-audit-trail">
        <Text style={styles.cardTitle}>Immutable audit</Text>
        {consoleAuditTrail.map((event) => (
          <View key={event.auditId} style={styles.auditRow} testID={`console-audit-${event.auditId}`}>
            <Text style={styles.auditId}>{event.auditId}</Text>
            <Text style={styles.body}>{event.actorId} · {event.reason} · {event.createdAt}</Text>
          </View>
        ))}
      </View>
    </ScrollView>
  );
}

export default function ConsoleHome() {
  return <ConsoleShell />;
}

export function TournamentInformationScreen(props: Omit<ConsoleShellProps, 'screenId'>) {
  return <ConsoleShell {...props} screenId="tournament-information" />;
}

export function SettingsScreen(props: Omit<ConsoleShellProps, 'screenId'>) {
  return <ConsoleShell {...props} screenId="settings" />;
}

export function EventsDivisionsScreen(props: Omit<ConsoleShellProps, 'screenId'>) {
  return <ConsoleShell {...props} screenId="events-divisions" />;
}

export function ApprovalScreen(props: Omit<ConsoleShellProps, 'screenId'>) {
  return <ConsoleShell {...props} screenId="approval" />;
}

export function ParticipantsScreen(props: Omit<ConsoleShellProps, 'screenId'>) {
  return <ConsoleShell {...props} screenId="participants" />;
}

export function PaymentRefundScreen(props: Omit<ConsoleShellProps, 'screenId'>) {
  return <ConsoleShell {...props} screenId="payment-refund" />;
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: adminDarkTokens.background },
  content: { gap: 16, padding: 20 },
  hero: { backgroundColor: adminDarkTokens.surface, borderColor: adminDarkTokens.line, borderRadius: 24, borderWidth: 1, gap: 8, padding: 20 },
  eyebrow: { color: adminDarkTokens.accent, fontSize: 12, fontWeight: '800', letterSpacing: 1, textTransform: 'uppercase' },
  title: { color: adminDarkTokens.foreground, fontSize: 28, fontWeight: '900' },
  subtitle: { color: adminDarkTokens.muted, fontSize: 15, lineHeight: 22 },
  nav: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
  navButton: { backgroundColor: adminDarkTokens.surface, borderColor: adminDarkTokens.line, borderRadius: 999, borderWidth: 1, paddingHorizontal: 12, paddingVertical: 10 },
  navButtonActive: { borderColor: adminDarkTokens.accent, backgroundColor: adminDarkTokens.accentSoft },
  navButtonText: { color: adminDarkTokens.foreground, fontWeight: '700' },
  card: { backgroundColor: adminDarkTokens.surfaceRaised, borderColor: adminDarkTokens.line, borderRadius: 20, borderWidth: 1, gap: 12, padding: 18 },
  cardKicker: { color: adminDarkTokens.muted, fontSize: 12, fontWeight: '700', textTransform: 'uppercase' },
  cardTitle: { color: adminDarkTokens.foreground, fontSize: 20, fontWeight: '900' },
  body: { color: adminDarkTokens.muted, fontSize: 14, lineHeight: 20 },
  statePanel: { backgroundColor: adminDarkTokens.surface, borderColor: adminDarkTokens.line, borderRadius: 16, borderWidth: 1, gap: 4, padding: 14 },
  stateTitle: { color: adminDarkTokens.foreground, fontSize: 16, fontWeight: '800' },
  stateBody: { color: adminDarkTokens.muted, fontSize: 14, lineHeight: 20 },
  record: { color: adminDarkTokens.foreground, fontSize: 14, lineHeight: 22 },
  emptyCopy: { color: adminDarkTokens.warning, fontSize: 14, fontWeight: '700' },
  rbacPanel: { borderColor: adminDarkTokens.line, borderRadius: 16, borderWidth: 1, gap: 4, padding: 14 },
  allowed: { color: adminDarkTokens.success, fontSize: 14, fontWeight: '800' },
  denied: { color: adminDarkTokens.danger, fontSize: 14, fontWeight: '800' },
  auditCard: { backgroundColor: adminDarkTokens.surface, borderColor: adminDarkTokens.line, borderRadius: 20, borderWidth: 1, gap: 12, padding: 18 },
  auditRow: { gap: 4 },
  auditId: { color: adminDarkTokens.accent, fontSize: 13, fontWeight: '800' },
});
