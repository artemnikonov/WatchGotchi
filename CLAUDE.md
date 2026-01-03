# WatchGotchi - AI Agent Rules

## Project Overview
WatchGotchi is a watchOS virtual pet simulation app. Classic 90s LCD aesthetic with pixel art graphics.

## Tech Stack
- Swift / SwiftUI
- watchOS only
- No external dependencies
- UserDefaults for persistence

## Architecture

### Key Files
- `Pet.swift` - Core class with enums, state, init, actions
- `Pet+Sleep.swift` - Sleep mechanics (manual + auto-sleep)
- `Pet+Evolution.swift` - Evolution system
- `Pet+Health.swift` - Health damage/regen, death
- `Pet+Coins.swift` - Coin earning and spending
- `Pet+Timers.swift` - Real-time degradation, recalculation
- `Pet+Simulation.swift` - Minute-by-minute simulation for long absences
- `Pet+TimeSecurity.swift` - Anti-cheat protection against time manipulation
- `Pet+Mess.swift` - Poop/mess mechanics
- `GameConfig.swift` - All balance constants
- `ContentView.swift` - Main game screen
- `PetLogicTests.swift` - Unit tests (87 tests)

---

## Game Algorithm

### 1. Stats System

**5 основных статов (0-100):**
| Stat | Degradation Interval | Action Cost (Coins) | Action Cost (Energy) | Restore Amount |
|------|---------------------|---------------------|----------------------|----------------|
| Food | 480s (8 min) | 2 | 3 | +15 |
| Hygiene | 1800s (30 min) | 1 | 2 | +20 |
| Energy | 900s (15 min) | 0 (sleep) | 0 | via sleep |
| Mood | 1200s (20 min) | 3 | 8 | +20 (mini-game) |
| Health | calculated | 5 | 5 | +25 |

**Деградация:**
- Каждые `decreaseInterval` секунд стат падает на 1
- Яйцо не деградирует
- Во сне: энергия восстанавливается, остальные статы падают

### 2. Evolution System

**Стадии:**
| Stage | Age Requirement | Sprite Size |
|-------|-----------------|-------------|
| Egg | 0 min | - |
| Baby | 5 min (hatch) | 7px |
| Child | 24 hours | 9px |
| Teen | 72 hours (3 days) | 11px |
| Adult | 168 hours (7 days) | 13px |

**Алгоритм:**
1. `checkEvolution()` вызывается каждую секунду
2. Проверяет время с `hatchTime` (для baby+) или `birthDate` (для egg)
3. Если прошло достаточно времени → `evolutionStage++`
4. При эволюции показываются звёзды вокруг питомца

### 3. Sleep System

**Два типа сна:**

**A) Ручной сон (кнопка):**
- `isSleeping = true`, `sleepStartTime = now`
- Энергия восстанавливается +1/мин
- Статы (food, hygiene, mood) ПАДАЮТ как обычно
- Автопробуждение при 100% энергии
- Игрок может разбудить раньше

**B) Автоматический сон (energy < 30%):**
- Когда энергия падает ниже 30% → питомец автоматически засыпает
- Спит до 100% энергии или пока игрок не разбудит
- Энергия +1/мин, остальные статы деградируют
- Яйцо не засыпает автоматически

**Защита от автосна:**
- После ручного пробуждения 5 минут защиты от автосна
- `manualWakeUpTime` отслеживает время пробуждения
- Позволяет игроку выполнить действия после пробуждения

### 4. Health System

**Урон здоровья (раз в час):**
```
if all stats >= 70 && mess == 0: +2 (regen)
if all stats >= 50: 0 (stable)
else:
  food == 0: -5
  food < 20: -3
  food < 40: -1
  hygiene < 20: -2
  hygiene < 40: -1
  energy < 20: -2
  energy < 40: -1
  mood < 20: -1
  mess >= 3: -2
  mess >= 1: -1
```

**Аккумулятор:**
- `healthDamageAccumulator` накапливает дробный урон
- Когда >= 1.0 → применяется целый урон

### 5. Death System

**Условие смерти:**
- Здоровье = 0 в течение 6 часов непрерывно
- `zeroHealthSince` отслеживает начало
- Если здоровье восстановилось → `zeroHealthSince = nil`

**После смерти:**
- `isDead = true`
- Показывается sick спрайт
- Действия недоступны
- Можно только Reset

### 6. Coin System

**Заработок:**
- +1 монета каждые 30 минут
- Максимум 20 монет
- `lastCoinTime` отслеживает время последнего начисления

**Траты:**
- Food: 2 coins
- Hygiene: 1 coin
- Mood: 3 coins
- Health: 5 coins
- Sleep: бесплатно

### 7. Mess System

**Появление:**
- Каждые 3 часа (10800 сек) появляется кучка
- Максимум 5 кучек
- Каждая кучка снижает hygiene на 15

**Уборка:**
- Действие Hygiene убирает 1 кучку
- `cleanOneMess()` удаляет последнюю позицию

### 8. Time Security (Anti-cheat)

**Файл:** `Pet+TimeSecurity.swift`

**Защита от перевода времени назад:**
- `sanitizeTimestamps()` — сбрасывает все даты "в будущем" на текущее время
- Вызывается при загрузке (`init()`) и при обнаружении аномалий
- Проверяемые поля: birthDate, hatchTime, lastHealthCheck, lastCoinTime, lastMessTime, sleepStartTime, zeroHealthSince, petTimes

**Начисление монет:**
- `calculateCoins()` начисляет монеты за пропущенное время
- Монеты ограничены maxCoins (20), но нет лимита на начисление за раз
- При lastCoinTime в будущем → сбрасывается на now

**Детекция манипуляций:**
- `detectTimeManipulation()` проверяет ключевые метки на "будущее"
- При обнаружении → `sanitizeTimestamps()` + пропуск текущего тика

**Timezone-safe:** Смена часового пояса (перелёты) не вызывает срабатывание защиты, т.к. `Date()` хранит UTC.

### 9. Time Recalculation

**При открытии приложения:**
```
recalculateAllStats(testNow:)
├── calculateCoins()
├── if secondsPassed > 60:
│   └── simulateAllStatsExact() // поминутная симуляция
│       ├── for each minute:
│       │   ├── check isSleeping / auto-sleep
│       │   ├── degrade/recover stats
│       │   ├── check health damage
│       │   └── check death
│       └── apply results
└── else:
    └── calculateRemaining() // таймерный подход
        ├── calculate missed ticks
        └── restart timers
```

**Симуляция vs Таймеры:**
- > 60 сек отсутствия → `simulateAllStatsExact()` (точно)
- <= 60 сек → `calculateRemaining()` + таймеры (быстро)

---

## Key Patterns
- All game constants in `GameConfig` (never hardcode values)
- Timer leak prevention: check `timers[attribute]?.isValid` before restart
- Race condition prevention: use timestamp guards
- `testNow` parameter for unit testing time-dependent logic

## Code Style

### Do
- Keep changes minimal and focused
- Use existing components and patterns
- Verify compilation before submitting
- Fix errors immediately

### Don't
- Create documentation files
- Add emoji unless requested
- Over-engineer
- Hardcode values (use GameConfig)

## Testing
- Test file: `PetLogicTests.swift`
- Use `testNow` parameter for time-controlled tests
- Auto-sleep when energy < 30% - account for this in tests
- Categories: Degradation, Boundaries, Sleep, AutoSleep, Health, Mess, Complex, Evolution, TimeSecurity, Coins, Actions, Clamping, Reset, Simulation, Lifecycle, Persistence, Attributes
