import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';
import { DatePipe, NgOptimizedImage } from '@angular/common';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatTooltipModule } from '@angular/material/tooltip';
import { DashboardAccount } from '../core/models';
import { POSTS_LABEL, compactNumber, fullNumber, platformIcon } from '../core/format';

interface Metric {
  label: string;
  value: string;
  title: string;
}

const SPARK_W = 120;
const SPARK_H = 36;

@Component({
  selector: 'app-platform-card',
  imports: [DatePipe, NgOptimizedImage, MatButtonModule, MatIconModule, MatTooltipModule],
  templateUrl: './platform-card.component.html',
  styleUrl: './platform-card.component.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { '[style.--brand]': 'account().color' },
})
export class PlatformCardComponent {
  readonly account = input.required<DashboardAccount>();
  readonly busy = input(false);
  readonly sync = output<void>();
  readonly disconnect = output<void>();

  protected readonly compactNumber = compactNumber;
  protected readonly fullNumber = fullNumber;

  readonly icon = computed(() => platformIcon(this.account().platform));

  readonly metrics = computed<Metric[]>(() => {
    const a = this.account();
    const list: Metric[] = [];
    if (a.views != null) list.push(this.metric('Views', a.views));
    if (a.likes != null) list.push(this.metric('Likes', a.likes));
    if (a.posts != null) list.push(this.metric(POSTS_LABEL[a.platform] ?? 'Posts', a.posts));
    return list;
  });

  readonly growthText = computed(() => {
    const g = this.account().growth;
    if (g == null) return null;
    return `${g > 0 ? '+' : ''}${g}%`;
  });

  /** SVG path of the follower history, scaled to the sparkline box. */
  readonly sparkline = computed(() => {
    const values = this.account()
      .history.map((h) => h.followers)
      .filter((v): v is number => v != null);
    if (values.length < 2) return null;
    const min = Math.min(...values);
    const max = Math.max(...values);
    const range = max - min || 1;
    const step = SPARK_W / (values.length - 1);
    const pad = 3;
    return values
      .map((v, i) => {
        const x = i * step;
        const y = pad + (SPARK_H - 2 * pad) * (1 - (v - min) / range);
        return `${i === 0 ? 'M' : 'L'}${x.toFixed(1)},${y.toFixed(1)}`;
      })
      .join(' ');
  });

  readonly sparkViewBox = `0 0 ${SPARK_W} ${SPARK_H}`;

  confirmDisconnect(): void {
    const a = this.account();
    if (confirm(`Disconnect ${a.platform_name} account "${a.username}"? Its history is deleted.`)) {
      this.disconnect.emit();
    }
  }

  private metric(label: string, value: number): Metric {
    return { label, value: compactNumber(value), title: fullNumber(value) };
  }
}
