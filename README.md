# executor

Use this package when you are building an executor yourself: Executor.Job.Inbox, Executor.Job.Priority by Executor.Job.Band, and Executor.Job.Schedule hold its jobs; Executor.Hosted is an executor a host loop drains; Executor.Runtime is its lifecycle.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/executor", branch: "main")`
- `.product(name: "Executor", package: "executor")`
- `.product(name: "Executor Test Support", package: "executor")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Executor` (library)
- `Executor Test Support` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Executor

- `Executor` (enum)
- `Executor.Affinity` (struct)
- `Executor.Hook` (enum)
- `Executor.Hook.Decision` (enum)
- `Executor.Hook.Interceptor` (struct)
- `Executor.Hook.Registration` (struct)
- `Executor.Hook.Slot` (enum)
- `Executor.Hop` (enum)
- `Executor.Hop.Count` (struct)
- `Executor.Hosted` (class)
- `Executor.Job` (enum)
- `Executor.Job.Band` (enum)
- `Executor.Job.Inbox` (typealias)
- `Executor.Job.Link` (struct)
- `Executor.Job.Priority` (struct)
- `Executor.Job.Schedule` (struct)
- `Executor.Runtime` (enum)
- `Executor.Wait` (enum)
- `Executor.Wait.Event` (enum)
