import { TestBed } from '@angular/core/testing';
import { provideZonelessChangeDetection } from '@angular/core';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AuthService } from './auth.service';

describe('AuthService', () => {
  let service: AuthService;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideZonelessChangeDetection(), provideHttpClient(), provideHttpClientTesting()],
    });
    service = TestBed.inject(AuthService);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('treats a 401 on the session check as logged out', () => {
    let result: unknown = 'pending';
    service.ensureSession().subscribe((u) => (result = u));
    http.expectOne('/api/v1/session').flush({ error: 'Not logged in' }, { status: 401, statusText: 'Unauthorized' });
    expect(result).toBeNull();
    expect(service.user()).toBeNull();
  });

  it('stores the user after login and does not ask again', () => {
    service.login('a@example.com', 'secret-password').subscribe();
    const req = http.expectOne('/api/v1/session');
    expect(req.request.method).toBe('POST');
    req.flush({ user: { id: 1, name: 'A', email: 'a@example.com' } });

    service.ensureSession().subscribe();
    http.expectNone('/api/v1/session');
    expect(service.user()?.email).toBe('a@example.com');
  });
});
