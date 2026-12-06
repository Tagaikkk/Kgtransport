import { Body, Controller, Get, Header, HttpCode, Param, ParseIntPipe, ParseUUIDPipe, Patch, Post, Query, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Request } from 'express';
import { AdminOnly, AuthAdmin, AuthUser, CurrentAdmin, CurrentUser, Public } from '../../../shared/auth/auth.decorators';
import { BillingService } from '../application/billing.service';
import { PaymentsService } from '../application/payments.service';
import { AdjustWalletDto, BuyShiftDto, HistoryQueryDto, PaymentsQueryDto, TopupDto, UpdateTariffDto } from './billing.dto';
import { presentPayment, presentTariff } from './billing.presenter';

@ApiTags('billing')
@ApiBearerAuth()
@Controller()
export class BillingController {
  constructor(
    private readonly billing: BillingService,
    private readonly payments: PaymentsService,
  ) {}

  @Public()
  @Get('billing/tariffs')
  async tariffs() {
    return (await this.billing.tariffs()).filter((t) => t.isActive).map(presentTariff);
  }

  @Public()
  @Get('billing/providers')
  providers() {
    return { providers: this.payments.enabledProviders() };
  }

  /** Баланс, активные смены и допуск к работе по каждому разделу. */
  @Get('me/wallet')
  async wallet(@CurrentUser() u: AuthUser) {
    const w = await this.billing.wallet(u.id);
    return {
      balance: w.wallet.balance,
      credit_limit: w.wallet.creditLimit,
      currency: 'KGS',
      shifts: w.shifts.map((s) => ({ module: s.module, starts_at: s.startsAt.toISOString(), ends_at: s.endsAt.toISOString() })),
      modules: w.modules.map((m) => ({
        module: m.module,
        tariff: m.tariff && presentTariff(m.tariff),
        can_work: m.access.allowed,
        via: m.access.allowed ? m.access.via : null,
        blocked_reason: m.access.allowed ? null : m.access.reason,
      })),
    };
  }

  @Get('me/wallet/transactions')
  async history(@CurrentUser() u: AuthUser, @Query() q: HistoryQueryDto) {
    const lines = await this.billing.history(u.id, q.before_id ?? null, q.limit ?? 30);
    return lines.map((l) => ({
      id: l.id, amount: l.amount, balance_after: l.balanceAfter, type: l.type, module: l.module,
      reference_type: l.refType, reference_id: l.refId, description: l.description, created_at: l.createdAt.toISOString(),
    }));
  }

  @Post('me/wallet/topups')
  async topup(@CurrentUser() u: AuthUser, @Body() dto: TopupDto) {
    return presentPayment(await this.payments.createTopup(u.id, dto.amount, dto.provider));
  }

  /** Приложение опрашивает после возврата со страницы оплаты. */
  @Get('me/wallet/topups/:id')
  async topupStatus(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string) {
    return presentPayment(await this.payments.get(u.id, id));
  }

  @Post('me/shifts')
  async buyShift(@CurrentUser() u: AuthUser, @Body() dto: BuyShiftDto) {
    const s = await this.billing.buyShift(u.id, dto.module, dto.idempotency_key);
    return { id: s.id, module: s.module, price: s.price, starts_at: s.startsAt.toISOString(), ends_at: s.endsAt.toISOString() };
  }
}

/** Колбэки агрегаторов: без JWT, доверие — только по подписи. */
@ApiTags('payments: callbacks')
@Public()
@Controller('payments')
export class PaymentCallbacksController {
  constructor(private readonly payments: PaymentsService) {}

  @Post('freedompay/result')
  @HttpCode(200)
  @Header('content-type', 'application/xml; charset=utf-8')
  freedomPayResult(@Req() req: Request, @Body() body: Record<string, unknown>) {
    const params = Object.fromEntries(Object.entries(body ?? {}).filter(([, v]) => typeof v === 'string')) as Record<string, string>;
    const script = req.path.split('/').filter(Boolean).pop() ?? 'result';
    return this.payments.handleFreedomPayResult(script, params);
  }
}

@ApiTags('admin: billing')
@ApiBearerAuth()
@AdminOnly('finance')
@Controller('admin')
export class AdminBillingController {
  constructor(
    private readonly billing: BillingService,
    private readonly payments: PaymentsService,
  ) {}

  @Get('tariffs')
  async tariffs() {
    return (await this.billing.tariffs()).map(presentTariff);
  }

  @Patch('tariffs/:id')
  @HttpCode(204)
  async updateTariff(@CurrentAdmin() a: AuthAdmin, @Param('id', ParseIntPipe) id: number, @Body() dto: UpdateTariffDto): Promise<void> {
    await this.billing.updateTariff(a.id, id, {
      shiftPrice: dto.shift_price,
      shiftHours: dto.shift_hours,
      commissionPercent: dto.commission_percent,
      commissionFixed: dto.commission_fixed,
      minBalanceToWork: dto.min_balance_to_work,
      isActive: dto.is_active,
    });
  }

  @Post('users/:id/wallet/adjust')
  async adjust(@CurrentAdmin() a: AuthAdmin, @Param('id', ParseUUIDPipe) id: string, @Body() dto: AdjustWalletDto) {
    const w = await this.billing.adjust(a.id, id, dto.amount, dto.reason);
    return { balance: w.balance };
  }

  @Get('payments')
  async list(@Query() q: PaymentsQueryDto) {
    return (await this.payments.list(q.status ?? null, q.limit ?? 50)).map((p) => ({ ...presentPayment(p), user: { id: p.userId, phone: p.phone } }));
  }

  @Get('finance/summary')
  async summary() {
    const s = await this.billing.financeSummary();
    return {
      platform_revenue: s.platformRevenue,
      gateway_clearing: s.gatewayClearing,
      user_balances: s.userBalances,
      commissions_today: s.commissionsToday,
      shifts_today: s.shiftsToday,
      topups_today: s.topupsToday,
    };
  }
}
