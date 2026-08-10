import { cleanup, fireEvent, render, screen } from '@testing-library/react-native';
import { router } from 'expo-router';
import {
  ApprovalScreen,
  ConsoleShell,
  EventsDivisionsScreen,
  ParticipantsScreen,
  PaymentRefundScreen,
  SettingsScreen,
  TournamentInformationScreen,
} from '../src/app';
import { consoleScreens } from '../src/admin/mockConsoleData';

jest.mock('expo-router', () => ({
  router: { push: jest.fn() },
  Stack: () => null,
}));

const mockPush = router.push as jest.Mock;

afterEach(() => {
  cleanup();
  mockPush.mockClear();
});

describe('Lane A2 admin console shell', () => {
  it('exposes exactly six console screens and no dashboard or settlement route', () => {
    render(<ConsoleShell />);

    expect(consoleScreens.map((screen) => screen.id)).toEqual([
      'tournament-information',
      'settings',
      'events-divisions',
      'approval',
      'participants',
      'payment-refund',
    ]);
    expect(screen.getAllByTestId(/^console-nav-/)).toHaveLength(6);
    expect(screen.queryByText(/dashboard/i)).toBeNull();
    expect(screen.queryByText(/settlement/i)).toBeNull();
  });

  it('routes with stable kebab-case selectors for all six screens', () => {
    render(<ConsoleShell />);

    for (const item of consoleScreens) {
      fireEvent.press(screen.getByTestId(`console-nav-${item.id}`));
      expect(mockPush).toHaveBeenCalledWith(item.route);
    }
  });

  it('renders each route component with a matching screen testID', () => {
    const routeComponents = [
      ['tournament-information', <TournamentInformationScreen key="info" />],
      ['settings', <SettingsScreen key="settings" />],
      ['events-divisions', <EventsDivisionsScreen key="events" />],
      ['approval', <ApprovalScreen key="approval" />],
      ['participants', <ParticipantsScreen key="participants" />],
      ['payment-refund', <PaymentRefundScreen key="payment" />],
    ] as const;

    render(<>{routeComponents.map(([, component]) => component)}</>);

    for (const [screenId] of routeComponents) {
      expect(screen.getByTestId(`console-screen-${screenId}`)).toBeTruthy();
    }
  });

  it('covers default, loading, empty, error, and permission-denied states', () => {
    const states = ['default', 'loading', 'empty', 'error', 'permission-denied'] as const;

    render(<>{states.map((state) => <ConsoleShell key={state} state={state} />)}</>);

    for (const state of states) {
      expect(screen.getByTestId(`console-state-${state}`)).toBeTruthy();
    }
  });

  it('fails closed for unauthorized privileged actions and hides records outside default state', () => {
    render(<ConsoleShell role="unauthorized" state="permission-denied" screenId="payment-refund" />);

    expect(screen.getByTestId('console-privileged-action-state')).toHaveTextContent(/Denied/);
    expect(screen.queryByTestId('console-record-list')).toBeNull();
    expect(screen.getByTestId('console-empty-records')).toHaveTextContent(/No privileged record/);
  });

  it('keeps immutable audit evidence visible for authorized default state', () => {
    render(<ConsoleShell role="operator" state="default" screenId="approval" />);

    expect(screen.getByTestId('console-h1-rbac-panel')).toHaveTextContent(/operator/);
    expect(screen.getByTestId('console-privileged-action-state')).toHaveTextContent(/Allowed/);
    expect(screen.getByTestId('console-immutable-audit-trail')).toHaveTextContent(/audit-console-001/);
    expect(screen.getByTestId('console-immutable-audit-trail')).toHaveTextContent(/operator-hong/);
  });
});
