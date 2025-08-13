#ifndef WINDOW_MANAGER_PLUGIN_H_
#define WINDOW_MANAGER_PLUGIN_H_

#include <flutter/method_call.h>
#include <flutter/method_result.h>
#include <flutter/binary_messenger.h>
#include <windows.h>

class WindowManagerPlugin {
public:
    static void RegisterWithRegistrar(flutter::BinaryMessenger* messenger, HWND window_handle);

private:
    static void HandleMethodCall(
        const flutter::MethodCall<flutter::EncodableValue>& method_call,
        std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
    
    static void SetClickThrough(HWND window, bool enabled);
    static void SetFullscreen(HWND window);
    static void SetAlwaysOnTop(HWND window, bool enabled);
};

#endif  // WINDOW_MANAGER_PLUGIN_H_