# executor

Use this package when you are building an executor yourself and need the job containers and signals it runs on: Executor.Job.Queue for a plain run queue, Executor.Job.Deque for per-worker work stealing, Executor.Job.Priority for jobs that must not run before a deadline, and Executor.Shutdown.Flag to tell workers to stop.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/executor", branch: "main")`
- `.product(name: "Executor", package: "executor")`
- `.product(name: "Executor Test Support", package: "executor")`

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
