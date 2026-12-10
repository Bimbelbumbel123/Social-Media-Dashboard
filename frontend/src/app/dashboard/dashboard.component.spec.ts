import { TestBed } from '@angular/core/testing';
import { provideZonelessChangeDetection } from '@angular/core';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { DashboardComponent } from './dashboard.component';
import { DashboardData } from '../core/models';

const data: DashboardData = {
  user: { id: 1, name: 'Test', email: 't@example.com' },
  days: 30,
  platforms: [
    { key: 'youtube', name: 'YouTube', color: '#E5251B', connect_path: '/auth/google_oauth2', configured: true, connected_accounts: 1 },
    { key: 'tiktok', name: 'TikTok', color: '#0E8F9A', connect_path: '/auth/tiktok', configured: false, connected_accounts: 0 },
  ],
  accounts: [
    {
      id: 1, platform: 'youtube', platform_name: 'YouTube', color: '#E5251B', username: 'chan',
      display_name: 'Channel', avatar_url: null, profile_url: null, followers: 150, likes: null,
      views: 1000, posts: 3, growth: 50, last_synced_at: null, last_sync_error: null,
      history: [
        { date: '2026-12-01', followers: 100, likes: null, views: null, posts: null },
        { date: '2026-12-10', followers: 150, likes: null, views: null, posts: null },
      ],
    },
    {
      id: 2, platform: 'tiktok', platform_name: 'TikTok', color: '#0E8F9A', username: 'tok',
      display_name: null, avatar_url: null, profile_url: null, followers: 20, likes: 5,
      views: null, posts: 1, growth: null, last_synced_at: null, last_sync_error: 'TikTok: expired',
      history: [{ date: '2026-12-10', followers: 20, likes: 5, views: null, posts: 1 }],
    },
  ],
  totals: { accounts: 2, followers: 170, likes: 5, views: 1000, posts: 4, average_growth: 50 },
};

describe('DashboardComponent', () => {
  let http: HttpTestingController;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [DashboardComponent],
      providers: [
        provideZonelessChangeDetection(),
        provideHttpClient(),
        provideHttpClientTesting(),
        provideRouter([]),
      ],
    }).compileComponents();
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  function render() {
    const fixture = TestBed.createComponent(DashboardComponent);
    fixture.detectChanges();
    http.expectOne((r) => r.url === '/api/v1/dashboard').flush(data);
    fixture.detectChanges();
    return fixture;
  }

  it('shows totals, connect buttons and account cards', () => {
    const el: HTMLElement = render().nativeElement;
    expect(el.textContent).toContain('170');
    expect(el.querySelectorAll('app-platform-card').length).toBe(2);
    const connect = el.querySelector<HTMLAnchorElement>('a.connect-btn');
    expect(connect?.href).toBe('http://localhost:3001/auth/google_oauth2');
    expect(el.textContent).toContain('Not configured');
    expect(el.textContent).toContain('TikTok: expired');
  });

  it('sums followers per day and carries missing days forward', () => {
    const component = render().componentInstance;
    expect(component.chartPoints()).toEqual([
      { date: '2026-12-01', value: 100 },
      { date: '2026-12-10', value: 170 },
    ]);
    component.chartSelection.set(2);
    expect(component.chartPoints()).toEqual([{ date: '2026-12-10', value: 20 }]);
  });

  it('reloads with the chosen range', () => {
    const component = render().componentInstance;
    component.setDays(90);
    const req = http.expectOne((r) => r.url === '/api/v1/dashboard');
    expect(req.request.params.get('days')).toBe('90');
    req.flush(data);
  });
});
