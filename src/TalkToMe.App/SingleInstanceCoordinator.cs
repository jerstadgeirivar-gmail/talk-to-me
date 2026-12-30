using System.IO;
using System.Security.Cryptography;
using System.Text;

namespace TalkToMe.App;

internal sealed class SingleInstanceCoordinator : IDisposable
{
    private const string DefaultMutexName = "Local\\TalkToMe.Application.Mutex";
    private const string DefaultActivationEventName = "Local\\TalkToMe.Application.Activate";
    private readonly Mutex _mutex;
    private readonly EventWaitHandle? _activationEvent;
    private readonly CancellationTokenSource? _cancellation;

    public SingleInstanceCoordinator(string? diagnosticDataDirectory = null)
    {
        string suffix = string.IsNullOrWhiteSpace(diagnosticDataDirectory)
            ? string.Empty
            : "." + Convert.ToHexString(SHA256.HashData(
                Encoding.UTF8.GetBytes(Path.GetFullPath(diagnosticDataDirectory).ToUpperInvariant())))[..16];
        string mutexName = DefaultMutexName + suffix;
        string activationEventName = DefaultActivationEventName + suffix;
        _mutex = new Mutex(initiallyOwned: true, mutexName, out bool isPrimary);
        IsPrimary = isPrimary;
        if (!isPrimary)
        {
#if !DEBUG
            using EventWaitHandle activationEvent = EventWaitHandle.OpenExisting(activationEventName);
            activationEvent.Set();
#endif
            return;
        }

        _activationEvent = new EventWaitHandle(
            initialState: false,
            EventResetMode.AutoReset,
            activationEventName);
        _cancellation = new CancellationTokenSource();
        _ = Task.Run(() => WaitForActivation(_cancellation.Token));
    }

    public event Action? ActivationRequested;

    public bool IsPrimary { get; }

    public void Dispose()
    {
        _cancellation?.Cancel();
        _activationEvent?.Set();
        _activationEvent?.Dispose();
        _cancellation?.Dispose();
        if (IsPrimary)
        {
            _mutex.ReleaseMutex();
        }

        _mutex.Dispose();
    }

    private void WaitForActivation(CancellationToken cancellationToken)
    {
        WaitHandle[] handles = [_activationEvent!, cancellationToken.WaitHandle];
        while (!cancellationToken.IsCancellationRequested)
        {
            int signaled = WaitHandle.WaitAny(handles);
            if (signaled == 0 && !cancellationToken.IsCancellationRequested)
            {
                ActivationRequested?.Invoke();
            }
        }
    }
}
