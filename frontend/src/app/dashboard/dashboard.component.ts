import {
  ChangeDetectionStrategy,
  Component,
  DestroyRef,
  OnInit,
  computed,
  inject,
  signal,
} from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { ActivatedRoute, Router } from '@angular/router';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatTooltipModule } from '@angular/material/tooltip';
import { DatePipe, NgOptimizedImage } from '@angular/common';
import { AuthService } from '../core/auth.service';
import { DashboardService } from '../core/dashboard.service';
import { DashboardAccount, DashboardData, PlatformInfo } from '../core/models';
import { compactNumber, fullNumber, platformIcon } from '../core/format';
import { PlatformCardComponent } from '../platform-card/platform-card.component';
import { ChartPoint, StatChartComponent } from '../stat-chart/stat-chart.component';

type Notice = { kind: 'success' | 'error'; text: string };

/** Neutral color for the "all accounts" series. */
const TOTAL_COLOR = '#257de0';

@Component({
  selector: 'app-dashboard',
  imports: [
    DatePipe,
    NgOptimizedImage,
    MatButtonModule,
    MatButtonToggleModule,
    MatIconModule,
    MatProgressBarModule,
    MatSelectModule,
    MatTooltipModule,
    PlatformCardComponent,
    StatChartComponent,
  ],
  templateUrl: './dashboard.component.html',
  styleUrl: './dashboard.component.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class DashboardComponent implements OnInit {
  private readonly api = inject(DashboardService);
  private readonly auth = inject(AuthService);
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly destroyRef = inject(DestroyRef);

  protected readonly compactNumber = compactNumber;
  protected readonly fullNumber = fullNumber;
  protected readonly platformIcon = platformIcon;
  protected readonly ranges = [7, 30, 90, 365];

  readonly user = this.auth.user;
  readonly data = signal<DashboardData | null>(null);
  readonly loading = signal(true);
  readonly days = signal(30);
  readonly syncingIds = signal<ReadonlySet<number>>(new Set());
  readonly syncingAll = signal(false);
  readonly notice = signal<Notice | null>(null);
  /** 'all' or an account id */
  readonly chartSelection = signal<'all' | number>('all');
  readonly showTable = signal(false);

  readonly accounts = computed(() => this.data()?.accounts ?? []);
  readonly platforms = computed(() => this.data()?.platforms ?? []);
  readonly totals = computed(() => this.data()?.totals);

  readonly selectedAccount = computed(() => {
    const sel = this.chartSelection();
    return sel === 'all' ? null : (this.accounts().find((a) => a.id === sel) ?? null);
  });

  readonly chartColor = computed(() => this.selectedAccount()?.color ?? TOTAL_COLOR);
  readonly chartLabel = computed(() => {
    const a = this.selectedAccount();
    return a ? `${a.platform_name} followers` : 'Total followers';
  });

  readonly chartPoints = computed<ChartPoint[]>(() => {
    const account = this.selectedAccount();
    if (account) {
      return account.history.map((h) => ({ date: h.date, value: h.followers }));
    }
    return this.totalHistory(this.accounts());
  });

  ngOnInit(): void {
    const params = this.route.snapshot.queryParamMap;
    const connected = params.get('connected');
    const error = params.get('error');
    if (error) {
      this.notice.set({ kind: 'error', text: error });
    } else if (connected) {
      const name = connected.charAt(0).toUpperCase() + connected.slice(1);
      this.notice.set({ kind: 'success', text: `${name} account connected.` });
    }
    if (connected || error) {
      this.router.navigate([], { queryParams: {}, replaceUrl: true });
    }
    this.load();
  }

  load(): void {
    this.loading.set(true);
    this.api.getDashboard(this.days()).subscribe({
      next: (data) => {
        this.data.set(data);
        this.loading.set(false);
        const sel = this.chartSelection();
        if (sel !== 'all' && !data.accounts.some((a) => a.id === sel)) {
          this.chartSelection.set('all');
        }
      },
      error: (err: HttpErrorResponse) => this.handleError(err, 'Could not load the dashboard.'),
    });
  }

  setDays(days: number): void {
    this.days.set(days);
    this.load();
  }

  connectUrl(platform: PlatformInfo): string {
    return this.api.connectUrl(platform);
  }

  syncAccount(account: DashboardAccount): void {
    this.syncingIds.update((ids) => new Set(ids).add(account.id));
    this.api.syncAccount(account.id).subscribe({
      next: (updated) => {
        this.stopSyncing(account.id);
        if (updated.last_sync_error) {
          this.notice.set({ kind: 'error', text: updated.last_sync_error });
        }
        this.load();
      },
      error: (err: HttpErrorResponse) => {
        this.stopSyncing(account.id);
        this.handleError(err, 'Refreshing failed.');
      },
    });
  }

  syncAll(): void {
    this.syncingAll.set(true);
    this.api.syncAll().subscribe({
      next: (res) => {
        this.syncingAll.set(false);
        this.notice.set(
          res.failed
            ? { kind: 'error', text: `${res.synced} refreshed, ${res.failed} failed – see the cards for details.` }
            : { kind: 'success', text: `${res.synced} accounts refreshed.` },
        );
        this.load();
      },
      error: (err: HttpErrorResponse) => {
        this.syncingAll.set(false);
        this.handleError(err, 'Refreshing failed.');
      },
    });
  }

  disconnect(account: DashboardAccount): void {
    this.api.disconnect(account.id).subscribe({
      next: () => {
        this.notice.set({ kind: 'success', text: `${account.platform_name} account disconnected.` });
        this.load();
      },
      error: (err: HttpErrorResponse) => this.handleError(err, 'Disconnecting failed.'),
    });
  }

  logout(): void {
    this.auth.logout().subscribe(() => this.router.navigate(['/login']));
  }

  isSyncing(id: number): boolean {
    return this.syncingAll() || this.syncingIds().has(id);
  }

  /** Sum of all accounts per day; a day without a snapshot reuses the last known value. */
  private totalHistory(accounts: DashboardAccount[]): ChartPoint[] {
    const dates = [...new Set(accounts.flatMap((a) => a.history.map((h) => h.date)))].sort();
    const last = new Map<number, number>();
    return dates.map((date) => {
      for (const a of accounts) {
        const point = a.history.find((h) => h.date === date);
        if (point?.followers != null) last.set(a.id, point.followers);
      }
      const values = [...last.values()];
      return { date, value: values.length ? values.reduce((s, v) => s + v, 0) : null };
    });
  }

  private stopSyncing(id: number): void {
    this.syncingIds.update((ids) => {
      const next = new Set(ids);
      next.delete(id);
      return next;
    });
  }

  private handleError(err: HttpErrorResponse, fallback: string): void {
    this.loading.set(false);
    if (err.status === 401) {
      this.auth.forget();
      this.router.navigate(['/login']);
      return;
    }
    const body = err.error as { error?: string } | null;
    this.notice.set({ kind: 'error', text: body?.error ?? fallback });
  }
}
