[![pub package](https://img.shields.io/pub/v/nstater.svg)](https://pub.dev/packages/nstater)
[![Docs](https://img.shields.io/badge/docs-wiki-blue)](https://github.com/NOTKATEAMmainAndroidDeveloper/nstater/wiki)
[![pub points](https://img.shields.io/pub/points/nstater)](https://pub.dev/packages/nstater)
[![likes](https://img.shields.io/pub/likes/nstater)](https://pub.dev/packages/nstater)

# NStater — lightweight state management with zero third-party dependencies

**NStater** is a minimal and fast way to manage state in Flutter. You control the lifecycle of controllers and reactive values yourself, using your own types and subscriptions.

**[Read the NStater Wiki](https://github.com/NOTKATEAMmainAndroidDeveloper/nstater/wiki)**

## 📦 Features

- **NVar** — a typed reactive variable that notifies listeners about changes
- **NField** — a widget that listens to an `NVar` and rebuilds only when the value actually changes
- **NController** — a base state controller class
- **NState** —  widget that creates a controller and manages its lifecycle
- **N.services** — a service locator for application-owned dependencies
- **N.navigation** — navigation without passing `BuildContext`
- **Ticker mixins** — use `AnimationController` directly in controllers
- **NLogger** — write diagnostics and colored messages to the debug console

## Installation

Requires Flutter 3.41.0 or later and Dart 3.11.0 or later within Dart 3.

```sh
flutter pub add nstater:^1.1.3
```

---

## ✨ Additional Features

- **Custom equality** — control when values are considered equal to optimize rebuilds
- **Selective rebuilds** — rebuild only when specific parts of state change
- No dependency on `ChangeNotifier`/`ValueNotifier`
- You can combine multiple `NVar` or `NController` instances on a single screen

---

## 🔍 Quick API

### `N.context`

Attach the application context builder once at the application root:

```dart
MaterialApp(
  builder: N.contextBuilder,
  navigatorKey: N.navigation.config.navigatorKey,
  home: const HomePage(),
);
```

`N.context` is then available during the first build of route contents and can
read application-level inherited widgets such as `Localizations` and
`MediaQuery`. `N.isContextReady` reports whether that subtree is mounted. A
Flutter `BuildContext` cannot exist before `runApp` mounts the widget tree.

### `N.navigation`

Attach the global navigator key once at the application root:

```dart
MaterialApp(
  navigatorKey: N.navigation.config.navigatorKey,
  home: const HomePage(),
);
```

Navigation is then available without a `BuildContext`:

```dart
final result = await N.navigation.to<String>(
  () => const DetailsPage(),
);

N.navigation.back('saved');

await N.navigation.off<void, void>(
  () => const LoginPage(),
  animation: NRouteAnimation.fade,
  duration: const Duration(milliseconds: 600),
);

await N.navigation.offAll<void>(
  () => const HomePage(),
  animation: NRouteAnimation.slideFromRight,
);
```

`to`, `off`, and `offAll` use `PageRouteBuilder`. The available presets are
`none`, `fade`, `fadeScale`, `scale`, `slideFromRight`, `slideFromLeft`,
`slideFromBottom`, and `slideFromTop`. `fade` is used by default.
Pass `duration` to override both the forward and reverse duration of any preset
for a particular navigation call.

Use `NRouteAnimation.custom` to compose fade, scale, and slide values:

```dart
await N.navigation.off<void, void>(
  () => const SplashScreen(),
  animation: const NRouteAnimation.custom(
    duration: Duration(milliseconds: 600),
    reverseDuration: Duration(milliseconds: 400),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    primary: NRouteEffects(
      opacity: (begin: 0, end: 1),
      scale: (begin: 0.92, end: 1),
      offset: (begin: Offset(0, 0.08), end: Offset.zero),
    ),
  ),
);
```

Use secondary ranges to animate a route while another route covers it. Configure
them on the route that will be covered:

```dart
const transition = NRouteAnimation.custom(
  secondarySnapshotMode: NRouteSnapshotMode.duringTransition,
  primary: NRouteEffects(offset: (begin: Offset(1, 0), end: Offset.zero)),
  secondary: NRouteEffects(
    opacity: (begin: 1, end: 0.85),
    scale: (begin: 1, end: 0.94),
    offset: (begin: Offset.zero, end: Offset(-0.04, 0)),
  ),
);
```

Use `NRouteSnapshotMode.duringTransition` to capture a separate snapshot for
each direction of the secondary transition. The default mode is `disabled`.
Flutter falls back to painting the live route if it contains a platform view.

Use `secondarySnapshotMode: NRouteSnapshotMode.whileCovered` on a route with
`maintainState: true` to hold its snapshot while the next route is open and
reuse it on the way back. The snapshot is released when the reverse transition
finishes.

For complete control, pass a Flutter `RouteTransitionsBuilder`:

```dart
await N.navigation.to<void>(
  () => const DetailsPage(),
  animation: NRouteAnimation.custom(
    duration: const Duration(milliseconds: 500),
    transitionsBuilder: (_, animation, secondaryAnimation, child) {
      return RotationTransition(turns: animation, child: child);
    },
  ),
);
```

Named routes keep the transition configured by `MaterialApp`. Arbitrary Flutter
routes are supported as well:

```dart
await N.navigation.toNamed<void>('/profile', arguments: userId);
await N.navigation.offNamed<void, void>('/login');
await N.navigation.offAllNamed<void>('/home');

await N.navigation.toRoute<void>(
  PageRouteBuilder<void>(
    pageBuilder: (_, animation, secondaryAnimation) => const DetailsPage(),
  ),
);
```

`N.navigation.isReady` indicates whether the navigator has been mounted, and
`N.navigation.context` exposes its current context when integration with a
Flutter API requires one. Calling a navigation operation before attaching the
key throws a descriptive `StateError`.

Use `forKey()` to get a navigation facade bound to a nested navigator:

```dart
final settingsNav = N.navigation.forKey('settings');

// Use settingsNav.config.navigatorKey as the key of the nested Navigator.
if (settingsNav.isReady) {
  settingsNav.to<void>(() => const SettingsDetailsPage());
}
```

Calling `forKey('settings')` again returns the same facade. Its `context` and
`isReady` refer to the nested navigator. It shares the key returned by
`navigatorAdditionalKey('settings')` and used by navigation calls with
`key: 'settings'`.

Set `config.defaultAnimation` on a navigator to reuse a transition:

```dart
N.navigation.config.defaultAnimation = NRouteAnimation.fadeScale;
settingsNav.config.defaultAnimation = NRouteAnimation.slideFromRight;
settingsNav.to<void>(() => const SettingsDetailsPage());
```

`to()`, `off()`, and `offAll()` use the call's explicit `animation` first,
then the target navigator's default, an inherited default, or fade. Set
`config.defaultAnimation` to `null` to inherit again. A supplied `duration` overrides
both transition durations. Named routes and `toRoute()` use their own transitions.

To allow a covered route to discard its widget tree, pass
`animation: const NRouteAnimation.custom(maintainState: false)` to `to()`, `off()`,
or `offAll()`. In versions before 1.1.0, `maintainState` was an argument on those methods.

### Bottom sheets

Bottom sheets work in a `WidgetsApp`. Return a `Container` from the sheet
builder to set its background color, corner radius, or margin.
To localize the modal barrier's dismiss action,
pass `barrierLabel` to `bottomSheet()`. Its default is `Dismiss`.

The modal barrier is transparent by default and still dismisses the sheet
when tapped. Use `bgAnimation: NBottomSheetBackground.dim` to animate dimming
on the covered route, or pass `barrierColor` to tint the modal barrier.

Attach `navigation.config.observer` to the corresponding Flutter navigator's
`observers` list to enable background effects.

```dart
await N.navigation.bottomSheet<void>(
  () => const DetailsPanel(),
  bgAnimation: NBottomSheetBackground.blurAndDim,
);
```

The effect applies to the route immediately below the sheet, including another
NStater sheet. For a home page, named route, or other Flutter route built
outside NStater's page helpers, wrap the page in `NRouteBackground` using the
same navigation facade. This also applies to a replacement page beneath an open sheet.

### `N.services`

Register and retrieve application-owned services without factories:

```dart
await N.services.register<ApiClient>(
  ApiClient(),
  dispose: (client) => client.close(),
);

await N.services.registerAsync<Database>(
  Database.open,
  dispose: (database) => database.close(),
);

final api = N.services.get<ApiClient>();
final database = await N.services.getAsync<Database>();
```

The combination of service type and optional `name` identifies a registration:

```dart
await N.services.register<ApiClient>(
  ProductionApiClient(),
  name: 'production',
);

final api = N.services.get<ApiClient>(name: 'production');
```

Registering the same type and name again is a normal replacement operation. The
old service is disposed, the new one is installed, and a replacement event is
emitted:

```dart
N.services.events.listen((event) {
  print('${event.type}: ${event.serviceType} (${event.name})');
});

await N.services.register<ApiClient>(newClient);
```

Services using the `NServiceMixin` mixin are marked with `isGlobal = true` when they
are registered. `NController` includes this contract automatically. Services
implementing `NDisposable` are also disposed automatically; other services can
provide a synchronous or asynchronous `dispose` callback. Registry events
contain only type and name metadata, and service instances are never written to
the diagnostic log.

```dart
final api = N.services.tryGet<ApiClient>();
final registered = N.services.isRegistered<ApiClient>();

await N.services.unregister<ApiClient>();
await N.services.reset();
```

During asynchronous replacement, synchronous `get<T>()` continues returning the
old ready service. `getAsync<T>()` waits for the pending replacement. If no old
instance exists yet, `get<T>()` throws a `StateError` with guidance to use
`getAsync<T>()`.

### `NLogger`

Use `NLoggerMixin` in a controller or service to call `logger()`, or create a
`const NLogger()` directly. Pass a Flutter `Color` to color the console output
when the console supports ANSI colors.

```dart
import 'package:flutter/widgets.dart';
import 'package:nstater/nstater.dart';

Future<void> logReady() async {
  const logger = NLogger();
  await logger.log('Service ready', color: const Color(0xFF40C4FF));
}
```

Use `logger.critical(obj: this, error: error.toString(), trace: stackTrace)`
to log an error with the object's runtime type.

### `NVar<T>`
Reactive value with subscribe / unsubscribe:

```dart
final n = NVar<int>(0);
n.addListener((v) => print('new value: $v'));
n.value = 42;
// new value: 42
print(n.value);
// 42
```

**Custom equality:**

```dart
// Use custom comparison for complex objects
final items = NVar<List<String>>(
  ['a', 'b'],
  isEqual: (old, new) => ListEquality().equals(old, new),
);
items.value = ['a', 'b']; // Won't notify listeners (content is equal)
```

### `NField<T>`
A widget that listens to an `NVar` and rebuilds only when the value actually changes:

```dart
NField<int>(
  data: counter,
  builder: (v) => Text('$v'),
);
```

**Selective rebuilds:**

```dart
class User {
  final String name;
  final int age;
  User(this.name, this.age);
}

final userVar = NVar<User>(User('John', 30));

// Rebuild ONLY when name changes, ignore age updates
NField<User>(
  data: userVar,
  shouldRebuild: (prev, curr) => prev.name != curr.name,
  builder: (user) => Text(user.name),
);
```

### `NController`
Base controller class with subscriptions and no dependencies:

```dart
class CounterController extends NController<CounterController> {
  int count = 0;

  void increment() {
    count++;
    update(); // Notify all listeners
  }

  @override
  void onInit() {
    // Called before the first widget build
    print('Controller initialized');
    super.onInit();
  }

  @override
  void onReady() {
    // Called after the first frame
    print('Controller ready');
    super.onReady();
  }

  @override
  void dispose() {
    // Clean up resources
    print('Controller disposed');
    super.dispose();
  }
  
  @override
  void beforeMount() {
    // Called before onInit
    print('Controller before mount');
    super.beforeMount();
  }
}
```

#### Animation controllers

Use `NSingleTickerProviderMixin` when a controller owns one active
`AnimationController`:

```dart
class MenuController extends NController<MenuController>
    with NSingleTickerProviderMixin<MenuController> {
  late final AnimationController animation;

  @override
  void onInit() {
    animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    super.onInit();
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }
}
```

Use `NTickerProviderMixin` instead when the controller owns multiple active
animation controllers:

```dart
class PageController extends NController<PageController>
    with NTickerProviderMixin<PageController> {
  late final AnimationController header;
  late final AnimationController content;

  @override
  void onInit() {
    header = AnimationController(vsync: this);
    content = AnimationController(vsync: this);
    super.onInit();
  }

  @override
  void dispose() {
    header.dispose();
    content.dispose();
    super.dispose();
  }
}
```

Always dispose animation controllers before calling `super.dispose()`. The
mixins also clean up any remaining tickers defensively and automatically mute
them when the surrounding `TickerMode` is disabled.


### `NState<C extends NController<C>>`
Builds UI based on a controller and automatically creates and disposes it:

```dart
NState<CounterController>(
  create: () => CounterController(),
  builder: (controller) => Column(
    children: [
      Text('Count: ${controller.count}'),
      ElevatedButton(
        onPressed: controller.increment,
        child: Text('Increment'),
      ),
    ],
  ),
);
```

The controller is created once for the lifetime of the `NState` element. Use a
different widget key when a new controller instance is required.

`NState` can also use a controller owned by `N.services`:

```dart
NState<AuthController>(
  create: N.services.get<AuthController>,
  builder: (controller) => AccountScreen(controller: controller),
);
```

The registry sets `controller.isGlobal` to true. `NState` still subscribes and
runs its widget lifecycle callbacks, but it never disposes a global controller.
Only its external owner can destroy it through `N.services.unregister`, service
replacement, or `N.services.reset()`.

### `NVarCombiner<R>`
Combine multiple `NVar` sources into a single computed value that automatically updates when any source changes:

```dart
final firstName = NVar<String>('John');
final lastName = NVar<String>('Doe');

// Combine two sources
final fullName = NVarCombiner(
  [firstName, lastName],
  () => '${firstName.value} ${lastName.value}',
);

print(fullName.value); // John Doe

firstName.value = 'Jane';
print(fullName.value); // Jane Doe
```

**Form validation example:**

```dart
final email = NVar<String>('');
final password = NVar<String>('');
final acceptTerms = NVar<bool>(false);

final isFormValid = NVarCombiner(
  [email, password, acceptTerms],
  () => email.value.contains('@') &&
      password.value.length >= 6 &&
      acceptTerms.value,
);

// Use in UI
NField<bool>(
  data: isFormValid,
  builder: (isValid) => ElevatedButton(
    onPressed: isValid ? _submit : null,
    child: Text('Submit'),
  ),
);
```

---

## ⚡ Performance Tips

1. **Use `shouldRebuild` in `NField`** to prevent unnecessary rebuilds when only specific parts of data change
2. **Use `isEqual` in `NVar`** for deep equality checks on complex objects (lists, maps)
3. **Dispose resources** — always call `super.dispose()` in controllers and `dispose()` on `NVar` instances
4. **Combine multiple `NVar`** — use separate reactive variables for independent state instead of one large object

---

## 📚 Lifecycle Methods

### NController
- `beforeMount()` — called before controller initialization
- `onInit()` — called before the first widget build
- `onReady()` — called after the first frame is complete
- `dispose()` — called when widget is removed from tree

### NVar / NVarCombiner
- `dispose()` — unsubscribe from all listeners and clean up resources

Disposal is terminal. After `dispose()`, new listeners and value updates are
ignored. Listener exceptions are reported through Flutter's error reporting
pipeline without preventing the remaining active listeners from running.

Use `isDisposed` when owner code needs to check whether an `NVar` or
`NController` is still active. `NVarCombiner` follows the same terminal
disposal contract and also accepts an optional `isEqual` callback for computed
result equality.

---

## 📄 License

MIT License — see [LICENSE](LICENSE) file for details.

---

## 🤝 Contributing

Issues and pull requests are welcome!
Visit [GitHub repository](https://github.com/NOTKATEAMmainAndroidDeveloper/nstater).
