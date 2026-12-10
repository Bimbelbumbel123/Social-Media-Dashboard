import {
  ChangeDetectionStrategy,
  Component,
  ElementRef,
  OnDestroy,
  effect,
  input,
  viewChild,
} from '@angular/core';
import {
  CategoryScale,
  Chart,
  Filler,
  LineController,
  LineElement,
  LinearScale,
  Plugin,
  PointElement,
  Tooltip,
} from 'chart.js';
import { fullNumber } from '../core/format';

Chart.register(LineController, LineElement, PointElement, LinearScale, CategoryScale, Tooltip, Filler);

export interface ChartPoint {
  date: string;
  value: number | null;
}

/** Vertical guide line at the hovered date. */
const crosshair: Plugin<'line'> = {
  id: 'crosshair',
  afterDatasetsDraw(chart) {
    const active = chart.tooltip?.getActiveElements();
    if (!active?.length) return;
    const { ctx, chartArea } = chart;
    const x = active[0].element.x;
    ctx.save();
    ctx.strokeStyle = 'rgba(0, 0, 0, 0.25)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(x, chartArea.top);
    ctx.lineTo(x, chartArea.bottom);
    ctx.stroke();
    ctx.restore();
  },
};

const dateLabel = new Intl.DateTimeFormat('en', { day: 'numeric', month: 'short' });

/** A single-series line chart (one account or the total of all accounts). */
@Component({
  selector: 'app-stat-chart',
  template: `
    <div class="chart-box">
      <canvas #canvas role="img" [attr.aria-label]="label() + ' over time'"></canvas>
    </div>
  `,
  styles: `
    .chart-box {
      position: relative;
      height: 300px;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StatChartComponent implements OnDestroy {
  readonly points = input.required<ChartPoint[]>();
  readonly color = input('#257de0');
  readonly label = input('Followers');

  private readonly canvas = viewChild.required<ElementRef<HTMLCanvasElement>>('canvas');
  private chart?: Chart<'line'>;

  constructor() {
    effect(() => this.render(this.points(), this.color(), this.label()));
  }

  ngOnDestroy(): void {
    this.chart?.destroy();
  }

  private render(points: ChartPoint[], color: string, label: string): void {
    const labels = points.map((p) => dateLabel.format(new Date(p.date)));
    const data = points.map((p) => p.value);

    if (this.chart) {
      this.chart.data.labels = labels;
      const dataset = this.chart.data.datasets[0];
      dataset.data = data;
      dataset.label = label;
      dataset.borderColor = color;
      dataset.backgroundColor = `${color}1A`;
      dataset.pointHoverBackgroundColor = color;
      this.chart.update();
      return;
    }

    this.chart = new Chart(this.canvas().nativeElement, {
      type: 'line',
      data: {
        labels,
        datasets: [
          {
            label,
            data,
            borderColor: color,
            backgroundColor: `${color}1A`,
            fill: true,
            borderWidth: 2,
            tension: 0.25,
            spanGaps: true,
            pointRadius: 0,
            pointHoverRadius: 5,
            pointHoverBackgroundColor: color,
            pointHoverBorderColor: '#fff',
            pointHoverBorderWidth: 2,
          },
        ],
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        interaction: { mode: 'index', intersect: false },
        plugins: {
          legend: { display: false },
          tooltip: {
            displayColors: false,
            callbacks: {
              label: (ctx) => `${ctx.dataset.label}: ${fullNumber(ctx.parsed.y)}`,
            },
          },
        },
        scales: {
          x: {
            grid: { display: false },
            ticks: { color: '#6b6b6b', maxTicksLimit: 8, maxRotation: 0 },
            border: { color: '#d9d9d9' },
          },
          y: {
            grid: { color: '#ececec' },
            border: { display: false },
            ticks: {
              color: '#6b6b6b',
              maxTicksLimit: 6,
              callback: (value) =>
                new Intl.NumberFormat('en', { notation: 'compact' }).format(Number(value)),
            },
          },
        },
      },
      plugins: [crosshair],
    });
  }
}
