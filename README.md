# Philonet Reading Timer

Philonet Reading Timer is a production-quality, read-it-later iOS application built in Swift and SwiftUI. It allows users to save articles from Safari using an iOS Share Extension, read them inside the app using `WKWebView`, and track reading durations with an active session timer. 

Crucially, the application incorporates a custom conflict-free synchronization model (Base-Session Merge Algorithm) that handles background transitions, process suspension, app crashes, and concurrent modifications from the share extension without losing tracked reading progress or causing double-counting.

---

## Technical Specifications & Architecture

The project conforms to modern iOS engineering standards utilizing an **MVVM (Model-View-ViewModel)** architectural pattern.

```mermaid
graph TD
    subgraph iOS System
        Safari[Safari / Share Sheet]
        Life[App Lifecycle Notifications]
    end

    subgraph Share Extension
        SE[ShareViewController]
    end

    subgraph Main App
        HV[HomeView]
        HVM[HomeViewModel]
        AV[ArticleReaderView]
        AVM[ArticleReaderViewModel]
        WV[WebView Representable]
        DP[DebugPanelView]
        
        RTM[ReadingTimerManager]
        ME[MergeEngine]
        PM[PersistenceManager]
        DL[DebugLogger]
    end
    
    Safari -->|Shares URL| SE
    SE -->|Saves new article| PM
    Life -->|Active/Inactive/Background| RTM
    
    HV -->|Triggers reload| HVM
    HVM -->|Loads articles| PM
    
    AV -->|Appears/Disappears| AVM
    AVM -->|Manages state| RTM
    AV -->|Renders article| WV
    
    RTM -->|Uses rules| ME
    RTM -->|Writes/Reads| PM
    RTM -->|Logs transactions| DL
    DP -->|Subscribes to state & logs| RTM
    DP -->|Reads entries| DL
```

### Components

1.  **`Article`** ([Article.swift](file:///E:/phinolet_ai/PhilonetReadingTimer/PhilonetReadingTimer/Models/Article.swift)): The primary entity representing metadata (UUID, URL, title, date added) and accumulated reading metrics.
2.  **`PersistenceManager`** ([PersistenceManager.swift](file:///E:/phinolet_ai/PhilonetReadingTimer/PhilonetReadingTimer/Services/PersistenceManager.swift)): Handles loading and updating serialized JSON data to a shared `UserDefaults` container. Incorporates automatic fallback to `UserDefaults.standard` if app group capabilities are not initialized in development environments.
3.  **`MergeEngine`** ([MergeEngine.swift](file:///E:/phinolet_ai/PhilonetReadingTimer/PhilonetReadingTimer/Services/MergeEngine.swift)): A stateless pure functional engine defining synchronization logic and resolution of memory vs. disk updates.
4.  **`ReadingTimerManager`** ([ReadingTimerManager.swift](file:///E:/phinolet_ai/PhilonetReadingTimer/PhilonetReadingTimer/Services/ReadingTimerManager.swift)): Controls the active timer, monitors global lifecycle notifications (`didBecomeActive`, `willResignActive`, `didEnterBackground`), and handles automatic periodic auto-saving.
5.  **`DebugLogger`** ([DebugLogger.swift](file:///E:/phinolet_ai/PhilonetReadingTimer/PhilonetReadingTimer/Services/DebugLogger.swift)): Centralized logging queue that captures synchronization details and records the developer-facing reasons behind all actions.
6.  **`ShareViewController`** ([ShareViewController.swift](file:///E:/phinolet_ai/PhilonetShareExtension/ShareViewController.swift)): Intercepts Safari share actions, parses input attachments, writes the new record to shared storage, and exits.

---

## The Base-Session Merge Algorithm

Reading timers are fragile: iOS apps are subject to abrupt background termination, process crashes, and concurrent database edits (such as a Share extension inserting items or writing files while the main app is running). 

To guarantee monotonic progression, prevent duplicate counting, and ensure idempotent crash recovery, the application implements the **Base-Session Merge Algorithm**.

### Mathematical Model

Let:
*   $T_{\text{disk}}$ be the reading duration currently stored in database/persistence.
*   $T_{\text{base}}$ be the baseline reading duration loaded when the reading session started or was last synced.
*   $t_{\text{session}}$ be the active elapsed time counted in memory since the timer started (or last synced).
*   $T_{\text{mem}} = T_{\text{base}} + t_{\text{session}}$ be the current runtime duration displayed to the user.

### Synchronization Rules

When synchronization is triggered:

1.  **If $T_{\text{disk}} > T_{\text{base}}$** (An external process updated the disk in the background, e.g. Share Extension or parallel Scene):
    $$\text{Final Value} = T_{\text{disk}} + t_{\text{session}}$$
    $$\text{New } T_{\text{base}} = T_{\text{disk}}$$
    $$\text{Reset } t_{\text{session}} = 0$$
    *   *Rationale*: This preserves the reading time added by the concurrent user session on top of the external database updates, preventing double-counting or overwriting the external save.

2.  **If $T_{\text{disk}} \le T_{\text{base}}$** (Normal path; memory is ahead of or equal to disk):
    $$\text{Final Value} = \max(T_{\text{mem}}, T_{\text{disk}})$$
    $$\text{New } T_{\text{base}} = \text{Final Value}$$
    $$\text{Reset } t_{\text{session}} = 0$$
    *   *Rationale*: The memory has advanced during reading. We push the memory state to disk and align our baseline to maintain monotonic progression.

---

## Setup & Run Instructions

### Prerequisites
*   A Mac running macOS 13 or newer
*   Xcode 14 or newer
*   iOS Simulator or Device running iOS 15 or newer

### Creating the Xcode Project

1.  Open Xcode and choose **File > New > Project**.
2.  Select **iOS > App** and name the project **PhilonetReadingTimer**.
3.  Configure options:
    *   **Organization Identifier**: `com.philonet`
    *   **Interface**: `SwiftUI`
    *   **Language**: `Swift`
4.  Once created, drag the folders from your workspace into the Xcode project navigator:
    *   `PhilonetReadingTimer/Models`
    *   `PhilonetReadingTimer/Services`
    *   `PhilonetReadingTimer/ViewModels`
    *   `PhilonetReadingTimer/Views`
    *   `PhilonetReadingTimer/App`
5.  Add a **Share Extension** target:
    *   In Xcode, choose **File > New > Target**.
    *   Select **iOS > Share Extension** and name it **PhilonetShareExtension**.
    *   Replace the boilerplate `ShareViewController.swift` with the one provided in [ShareViewController.swift](file:///E:/phinolet_ai/PhilonetReadingTimer/PhilonetShareExtension/ShareViewController.swift).
6.  Add a **Unit Testing Bundle**:
    *   Select **File > New > Target > iOS Unit Testing Bundle** and name it **PhilonetReadingTimerTests**.
    *   Add the test files from `PhilonetReadingTimerTests/` into this target.

### Setting Up App Groups (For Share Sheet Sync)

To enable data sharing between the main App and the Share Extension, you must configure App Groups:

1.  Select the root **PhilonetReadingTimer** project in the Xcode Sidebar.
2.  Select the **PhilonetReadingTimer** target, go to **Signing & Capabilities**, click **+ Capability**, and select **App Groups**.
3.  Click `+` under App Groups and add `group.com.philonet.ReadingTimer`.
4.  Repeat the same process for the **PhilonetShareExtension** target: add the App Groups capability and check `group.com.philonet.ReadingTimer`.
5.  *Note: If testing on Simulator without paid developer profiles, the application will automatically fall back to local sandboxed storage. You can still test all core merge rules, crashes, and external writes using the simulations in the Debug Panel!*

---

## Verification & Testing

### Running Unit Tests
In Xcode:
1.  Select the **PhilonetReadingTimerTests** scheme.
2.  Press **Cmd + U** to run all tests.
3.  This executes the functional logic inside `MergeEngineTests`, `ReadingTimerManagerTests`, and `PersistenceManagerTests` which guarantee recovery from stale writes and regression blocks.

### Manual Verification Script (Demo Video Steps)
To record a screen recording showing the implementation correctness:

1.  **Launch the App**:
    *   The app displays the empty reading list.
2.  **Add a Test Article**:
    *   Use the "Add Article Manually" form.
    *   Input: `Title: Swift Architecture`, `URL: https://developer.apple.com/swift/`.
    *   Click **Add to List**.
3.  **Initiate Reading session**:
    *   Tap the newly created item. The WebView opens.
    *   Notice the floating pill at the bottom starts ticking from `0s` up to `5s`, `6s` etc.
4.  **Open Developer Debug console**:
    *   Tap the **Ladybug** icon on the top right.
    *   Examine the real-time metrics:
        *   `In-Memory Session Elapsed` ticks up every second.
        *   `Total Memory Time` and `Persisted Disk Time` sync automatically every 5 seconds.
5.  **Simulate background suspension**:
    *   On the simulator, press **Cmd + Shift + H** to background the app (or click **Force Sync** to simulate a write).
    *   Reopen the app, look at the synchronization reasoning logs:
        *   See the log "Lifecycle Transition: App moved to: Inactive/Background".
        *   See "Merge Synchronization: Disk (Xs) <= Base (Xs) [Memory Authoritative]".
6.  **Simulate an External Process Write (Share Extension)**:
    *   While reading is running, tap the **Ext. Disk +30s** button in the Debug console.
    *   Notice the `Persisted Disk Time` immediately goes up by 30 seconds, while our `In-Memory Session Elapsed` and `Baseline` remain unchanged.
    *   Wait for the 5-second auto-save to trigger (or tap **Force Sync**).
    *   Examine the reasoning log that appears:
        *   `Merge Synchronization`
        *   Reason: *"Disk (130s) > Base (100s) [External Update Detected]. Merged active session elapsed time (X.Xs) on top of new disk baseline..."*
        *   This confirms we added the user's active session time on top of the external database edit without overwrite or duplicate drift.
7.  **Simulate Crash and Recovery**:
    *   Wait until total time is e.g. 50s.
    *   Tap the **Simulate Crash** button.
    *   *Observation*: In-memory timer resets, but the app immediately loads the last-saved state from disk (e.g. 50s) and resumes.
    *   Look at the log reasoning: *"Crash Recovery: Relaunched session. Restored state using latest disk value: 50.0s."*
