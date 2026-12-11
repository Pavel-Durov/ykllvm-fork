; RUN: llc -mtriple=x86_64-- --yk-stackmap-add-locs --x86-asm-syntax=intel < %s | FileCheck %s

; The X86FixupBWInsts pass widens an 8/16-bit stack reload into a
; zero-extending load, which the yk additional locations analysis doesn't
; recognise as a reload. The pass is skipped in functions that yk can trace.

declare void @llvm.experimental.stackmap(i64, i32, ...)
declare preserve_nonecc void @g()

; A function that yk can trace: the reload stays a plain load.
;
; CHECK-LABEL: unopt:
; CHECK: mov word ptr [rbp - 42], ax
; CHECK: mov ax, word ptr [rbp - 42]
define i16 @unopt(ptr %p) {
  %x = load volatile i16, ptr %p
  ; `preserve_none` clobbers every register, forcing `%x` onto the stack.
  call preserve_nonecc void @g()
  call void (i64, i32, ...) @llvm.experimental.stackmap(i64 1, i32 0, i16 %x)
  ret i16 %x
}

; The same function marked `yk_outline`, which yk can't trace: the reload is
; widened as usual.
;
; CHECK-LABEL: opt:
; CHECK: mov word ptr [rbp - 42], ax
; CHECK: movzx eax, word ptr [rbp - 42]
define i16 @opt(ptr %p) "yk_outline" {
  %x = load volatile i16, ptr %p
  call preserve_nonecc void @g()
  call void (i64, i32, ...) @llvm.experimental.stackmap(i64 2, i32 0, i16 %x)
  ret i16 %x
}

; The stackmap of `unopt` tracks the spill slot of the reloaded value.
;
; CHECK-LABEL: __LLVM_StackMaps:
; CHECK:      .long .Ltmp{{[0-9]+}}-unopt
; CHECK-NEXT: .short 0
; CHECK-NEXT: .short 1
; CHECK-NEXT: .byte 1
; CHECK-NEXT: .byte 1
; CHECK-NEXT: .byte 0
; CHECK-NEXT: .short 2
; CHECK-NEXT: .short 0
; CHECK-NEXT: .short 0
; The value has 1 extra location: its spill slot at `rbp - 42`.
; CHECK-NEXT: .short 1
; CHECK-NEXT: .short -42
