import { HttpClient } from '@angular/common/http';
import { Injectable, inject, signal } from '@angular/core';
import { Observable, catchError, map, of, tap } from 'rxjs';
import { User } from './models';

interface UserResponse {
  user: User;
}

@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly http = inject(HttpClient);

  /** undefined = not checked yet, null = logged out */
  readonly user = signal<User | null | undefined>(undefined);

  /** Asks the backend once whether a session exists. */
  ensureSession(): Observable<User | null> {
    const known = this.user();
    if (known !== undefined) {
      return of(known);
    }
    return this.http.get<UserResponse>('/api/v1/session').pipe(
      map((res) => res.user),
      catchError(() => of(null)),
      tap((user) => this.user.set(user)),
    );
  }

  login(email: string, password: string): Observable<User> {
    return this.http
      .post<UserResponse>('/api/v1/session', { email, password })
      .pipe(map((res) => this.store(res.user)));
  }

  register(name: string, email: string, password: string): Observable<User> {
    return this.http
      .post<UserResponse>('/api/v1/registrations', { user: { name, email, password } })
      .pipe(map((res) => this.store(res.user)));
  }

  logout(): Observable<void> {
    return this.http.delete<void>('/api/v1/session').pipe(tap(() => this.user.set(null)));
  }

  /** Called when the backend answers 401, e.g. after the session expired. */
  forget(): void {
    this.user.set(null);
  }

  private store(user: User): User {
    this.user.set(user);
    return user;
  }
}
