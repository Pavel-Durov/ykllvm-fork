// RUN: %clang_cc1 -triple x86_64-linux-gnu %s -emit-llvm -o /dev/null -verify

// Check that casting `obj->*pmf` to a function pointer results in error if
// `this` offset is not zero i.e if its used with multi inheritance.

struct B1 {
  virtual int b1();
};
struct B2 {
  virtual int b2();
};
struct C : B1, B2 {};

int (*adjusted(C *p))(C *) {
  return (int (*)(C *))(p->*static_cast<int (C::*)()>(&B2::b2)); // expected-error {{only a member function with a zero 'this' offset can be cast to a function pointer}}
}
