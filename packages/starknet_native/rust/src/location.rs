use std::ffi::{CString, c_char};
use std::sync::OnceLock;

// The Dart code-asset resolver locates this symbol. FRB can then open the
// same module even when the consumer runs outside the package directory.
#[unsafe(no_mangle)]
pub extern "C" fn starknet_native_module_path() -> *const c_char {
    static PATH: OnceLock<Option<CString>> = OnceLock::new();
    PATH.get_or_init(module_path)
        .as_ref()
        .map_or(std::ptr::null(), |path| path.as_ptr())
}

#[cfg(windows)]
fn module_path() -> Option<CString> {
    use std::ffi::c_void;
    #[link(name = "kernel32")]
    unsafe extern "system" {
        fn GetModuleHandleExW(flags: u32, address: *const u16, out: *mut *mut c_void) -> i32;
        fn GetModuleFileNameW(module: *mut c_void, path: *mut u16, size: u32) -> u32;
    }
    let mut module = std::ptr::null_mut();
    let mut path = vec![0u16; 32768];
    // FROM_ADDRESS | UNCHANGED_REFCOUNT uses our function's owning module.
    let found =
        unsafe { GetModuleHandleExW(6, starknet_native_module_path as *const u16, &mut module) };
    if found == 0 {
        return None;
    }
    let size = unsafe { GetModuleFileNameW(module, path.as_mut_ptr(), path.len() as u32) } as usize;
    if size == 0 || size >= path.len() {
        return None;
    }
    CString::new(String::from_utf16(&path[..size]).ok()?).ok()
}

#[cfg(unix)]
fn module_path() -> Option<CString> {
    use std::ffi::CStr;
    let mut info = std::mem::MaybeUninit::<libc::Dl_info>::uninit();
    let found = unsafe { libc::dladdr(starknet_native_module_path as *const _, info.as_mut_ptr()) };
    if found == 0 {
        return None;
    }
    let name = unsafe { info.assume_init().dli_fname };
    if name.is_null() {
        return None;
    }
    Some(unsafe { CStr::from_ptr(name) }.to_owned())
}
