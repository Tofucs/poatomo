#include "window_manager_plugin.h"
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <flutter/encodable_value.h>
#include <windows.h>

// Global window handle for this simple implementation
static HWND g_window_handle = nullptr;

void WindowManagerPlugin::RegisterWithRegistrar(flutter::BinaryMessenger* messenger, HWND window_handle) {
    auto channel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
        messenger, "window_manager",
        &flutter::StandardMethodCodec::GetInstance());

    // Store window handle globally
    g_window_handle = window_handle;
    
    channel->SetMethodCallHandler([](const auto& call, auto result) {
        HandleMethodCall(call, std::move(result));
    });
}

void WindowManagerPlugin::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
    
    if (method_call.method_name() == "setClickThrough") {
        // Store arguments in a variable to create l-value for std::get_if
        const auto& arguments = method_call.arguments();
        if (const bool* enabled = std::get_if<bool>(&*arguments)) {
            SetClickThrough(g_window_handle, *enabled);
            result->Success();
        } else {
            result->Error("INVALID_ARGUMENT", "Expected boolean argument");
        }
    } else if (method_call.method_name() == "setFullScreen") {
        const auto& arguments = method_call.arguments();
    if (const bool* enabled = std::get_if<bool>(&*arguments)) {
        if (*enabled) {
            SetFullscreen(g_window_handle);
        } else {
            // optional exit fullscreen
        }
        result->Success();
    } else {
        result->Error("INVALID_ARGUMENT", "Expected boolean argument");
    }
    } else if (method_call.method_name() == "setAlwaysOnTop") {
        const auto& arguments = method_call.arguments();
        if (const bool* enabled = std::get_if<bool>(&*arguments)) {
            SetAlwaysOnTop(g_window_handle, *enabled);
            result->Success();
        } else {
            result->Error("INVALID_ARGUMENT", "Expected boolean argument");
        }
    } 
    else if (method_call.method_name() == "getMousePosition") {
        // NEW METHOD: Get mouse position relative to window
        POINT mousePos;
        if (GetCursorPos(&mousePos)) {
            // Convert screen coordinates to window coordinates
            if (ScreenToClient(g_window_handle, &mousePos)) {
                flutter::EncodableMap position_map;
                position_map[flutter::EncodableValue("x")] = flutter::EncodableValue(static_cast<double>(mousePos.x));
                position_map[flutter::EncodableValue("y")] = flutter::EncodableValue(static_cast<double>(mousePos.y));
                result->Success(flutter::EncodableValue(position_map));
            } else {
                result->Error("CONVERSION_FAILED", "Failed to convert coordinates");
            }
        } else {
            result->Error("GET_CURSOR_FAILED", "Failed to get cursor position");
        }
    } else {
        result->NotImplemented();
    }
}

void WindowManagerPlugin::SetClickThrough(HWND window, bool enabled) {
    LONG_PTR exStyle = GetWindowLongPtr(window, GWL_EXSTYLE);
    if (enabled) {
        // Make window click-through
        exStyle |= WS_EX_TRANSPARENT | WS_EX_LAYERED;
    } else {
        // Make window interactive
        exStyle &= ~WS_EX_TRANSPARENT;
        // Keep WS_EX_LAYERED for transparency
    }
    SetWindowLongPtr(window, GWL_EXSTYLE, exStyle);
    
    // Update the window
    SetWindowPos(window, NULL, 0, 0, 0, 0, 
                SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED);
}

void WindowManagerPlugin::SetFullscreen(HWND window) {
    // Get screen dimensions
    int screenWidth = GetSystemMetrics(SM_CXSCREEN);
    int screenHeight = GetSystemMetrics(SM_CYSCREEN);
    
    // Remove window frame and make borderless
    LONG_PTR style = GetWindowLongPtr(window, GWL_STYLE);
    style &= ~(WS_OVERLAPPEDWINDOW | WS_CAPTION | WS_THICKFRAME | WS_MINIMIZE | WS_MAXIMIZE | WS_SYSMENU);
    style |= WS_POPUP;
    SetWindowLongPtr(window, GWL_STYLE, style);
    
    // Set extended style for layered window (for transparency)
    LONG_PTR exStyle = GetWindowLongPtr(window, GWL_EXSTYLE);
    exStyle |= WS_EX_LAYERED;
    SetWindowLongPtr(window, GWL_EXSTYLE, exStyle);
    
    // Position window to cover entire screen
    SetWindowPos(window, HWND_TOP, 0, 0, screenWidth, screenHeight, 
                SWP_FRAMECHANGED | SWP_SHOWWINDOW);
}

void WindowManagerPlugin::SetAlwaysOnTop(HWND window, bool enabled) {
    HWND insertAfter = enabled ? HWND_TOPMOST : HWND_NOTOPMOST;
    SetWindowPos(window, insertAfter, 0, 0, 0, 0, 
                SWP_NOMOVE | SWP_NOSIZE | SWP_SHOWWINDOW);
}