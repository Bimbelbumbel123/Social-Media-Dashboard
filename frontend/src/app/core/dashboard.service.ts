import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';
import { BACKEND_URL } from './config';
import { DashboardAccount, DashboardData, PlatformInfo, SyncResult } from './models';

@Injectable({ providedIn: 'root' })
export class DashboardService {
  private readonly http = inject(HttpClient);

  getDashboard(days: number): Observable<DashboardData> {
    return this.http.get<DashboardData>('/api/v1/dashboard', { params: { days } });
  }

  syncAccount(id: number): Observable<DashboardAccount> {
    return this.http.post<DashboardAccount>(`/api/v1/accounts/${id}/sync`, {});
  }

  syncAll(): Observable<SyncResult> {
    return this.http.post<SyncResult>('/api/v1/accounts/sync', {});
  }

  disconnect(id: number): Observable<void> {
    return this.http.delete<void>(`/api/v1/accounts/${id}`);
  }

  /** Full-page navigation: the OAuth flow leaves the app and comes back. */
  connectUrl(platform: PlatformInfo): string {
    return `${BACKEND_URL}${platform.connect_path}`;
  }
}
