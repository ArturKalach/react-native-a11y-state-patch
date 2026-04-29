package com.a11ystatepatch

import com.facebook.react.bridge.ReactApplicationContext

class A11yStatePatchModule(reactContext: ReactApplicationContext) :
  NativeA11yStatePatchSpec(reactContext) {

  override fun multiply(a: Double, b: Double): Double {
    return a * b
  }

  companion object {
    const val NAME = NativeA11yStatePatchSpec.NAME
  }
}
