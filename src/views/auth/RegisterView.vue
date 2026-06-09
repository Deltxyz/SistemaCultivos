<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '../../stores/auth'
import type { UserRole } from '../../lib/types'

const auth = useAuthStore()
const router = useRouter()

const form = ref({
  nombre: '',
  apellidos: '',
  email: '',
  telefono: '',
  password: '',
  confirmPassword: '',
  role: 'productor' as UserRole,
})
const loading = ref(false)
const error = ref('')
const success = ref(false)
const showPass = ref(false)

async function handleRegister() {
  error.value = ''
  if (!form.value.nombre || !form.value.apellidos || !form.value.email || !form.value.password) {
    error.value = 'Completa todos los campos obligatorios.'
    return
  }
  if (form.value.password.length < 6) {
    error.value = 'La contraseña debe tener al menos 6 caracteres.'
    return
  }
  if (form.value.password !== form.value.confirmPassword) {
    error.value = 'Las contraseñas no coinciden.'
    return
  }
  loading.value = true
  try {
    await auth.signUp(form.value.email, form.value.password, {
      nombre: form.value.nombre,
      apellidos: form.value.apellidos,
      telefono: form.value.telefono,
      role: form.value.role,
    })
    if (auth.isAuthenticated) {
      router.push('/dashboard')
    } else {
      success.value = true
    }
  } catch (e: unknown) {
    const msg = e instanceof Error ? e.message : String(e)
    if (msg.includes('already registered')) {
      error.value = 'Este correo ya está registrado.'
    } else {
      error.value = msg
    }
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="min-h-screen flex bg-gradient-to-br from-primary-50 via-white to-earth-50">
    <!-- Left panel -->
    <div class="hidden lg:flex lg:w-5/12 bg-gradient-to-br from-primary-700 to-primary-900 relative overflow-hidden">
      <img
        src="https://images.pexels.com/photos/1105019/pexels-photo-1105019.jpeg?auto=compress&cs=tinysrgb&w=1200"
        alt="Biohuerto"
        class="absolute inset-0 w-full h-full object-cover mix-blend-overlay opacity-25"
      />
      <div class="relative z-10 flex flex-col justify-center px-10 text-white">
        <div class="text-4xl mb-4">🌱</div>
        <h1 class="text-2xl font-bold mb-3 leading-tight">
          Únete al ecosistema<br />de biohuertos urbanos
        </h1>
        <p class="text-primary-200 text-sm leading-relaxed max-w-xs">
          Regístrate como productor para gestionar tus cultivos, o como comprador para adquirir productos agroecológicos directamente.
        </p>
        <div class="mt-8 space-y-4">
          <div class="bg-white/10 rounded-xl p-4">
            <div class="text-base font-semibold mb-1">🌿 Productor</div>
            <div class="text-xs text-primary-200">Registra biohuertos, cultivos, monitorea variables y publica cosechas.</div>
          </div>
          <div class="bg-white/10 rounded-xl p-4">
            <div class="text-base font-semibold mb-1">🛒 Comprador</div>
            <div class="text-xs text-primary-200">Descubre productos ecológicos frescos directamente del productor.</div>
          </div>
        </div>
      </div>
    </div>

    <!-- Right panel -->
    <div class="flex-1 flex items-center justify-center p-6 overflow-y-auto">
      <div class="w-full max-w-md py-6">
        <div class="flex items-center gap-2 mb-6 lg:hidden">
          <span class="text-2xl">🌿</span>
          <span class="font-bold text-gray-900 text-lg">BioHuertos USAT</span>
        </div>

        <div class="mb-6">
          <h2 class="text-2xl font-bold text-gray-900">Crear cuenta</h2>
          <p class="text-gray-500 text-sm mt-1">Regístrate para empezar</p>
        </div>

        <!-- Success -->
        <div v-if="success" class="alert-success mb-4">
          <span>✅</span>
          <span>Cuenta creada exitosamente. Revisa tu correo para confirmar.</span>
        </div>

        <div v-if="error" class="alert-error mb-4">
          <span>⚠️</span>
          <span>{{ error }}</span>
        </div>

        <form v-if="!success" @submit.prevent="handleRegister" class="space-y-4">
          <!-- Role -->
          <div class="form-group">
            <label class="label">Tipo de usuario *</label>
            <div class="grid grid-cols-2 gap-3">
              <label
                class="flex items-center gap-3 p-3 rounded-xl border-2 cursor-pointer transition-all"
                :class="form.role === 'productor' ? 'border-primary-500 bg-primary-50' : 'border-gray-200 hover:border-gray-300'"
              >
                <input v-model="form.role" type="radio" value="productor" class="hidden" />
                <span class="text-xl">🌿</span>
                <div>
                  <div class="text-sm font-semibold text-gray-800">Productor</div>
                  <div class="text-xs text-gray-500">Gestiona biohuertos</div>
                </div>
              </label>
              <label
                class="flex items-center gap-3 p-3 rounded-xl border-2 cursor-pointer transition-all"
                :class="form.role === 'comprador' ? 'border-blue-500 bg-blue-50' : 'border-gray-200 hover:border-gray-300'"
              >
                <input v-model="form.role" type="radio" value="comprador" class="hidden" />
                <span class="text-xl">🛒</span>
                <div>
                  <div class="text-sm font-semibold text-gray-800">Comprador</div>
                  <div class="text-xs text-gray-500">Compra productos</div>
                </div>
              </label>
            </div>
          </div>

          <div class="form-grid">
            <div class="form-group">
              <label class="label">Nombre *</label>
              <input v-model="form.nombre" type="text" class="input" placeholder="Juan" required />
            </div>
            <div class="form-group">
              <label class="label">Apellidos *</label>
              <input v-model="form.apellidos" type="text" class="input" placeholder="Pérez García" required />
            </div>
          </div>

          <div class="form-group">
            <label class="label">Correo electrónico *</label>
            <input v-model="form.email" type="email" class="input" placeholder="tu@correo.com" required />
          </div>

          <div class="form-group">
            <label class="label">Teléfono</label>
            <input v-model="form.telefono" type="tel" class="input" placeholder="+51 999 999 999" />
          </div>

          <div class="form-grid">
            <div class="form-group">
              <label class="label">Contraseña *</label>
              <div class="relative">
                <input
                  v-model="form.password"
                  :type="showPass ? 'text' : 'password'"
                  class="input pr-10"
                  placeholder="••••••••"
                  required
                  minlength="6"
                />
                <button type="button" class="absolute right-3 top-1/2 -translate-y-1/2 text-gray-400 hover:text-gray-600" @click="showPass = !showPass">
                  {{ showPass ? '🙈' : '👁️' }}
                </button>
              </div>
            </div>
            <div class="form-group">
              <label class="label">Confirmar contraseña *</label>
              <input
                v-model="form.confirmPassword"
                type="password"
                class="input"
                placeholder="••••••••"
                required
              />
            </div>
          </div>

          <button type="submit" class="btn-primary w-full py-2.5 mt-2" :disabled="loading">
            <span v-if="loading">Creando cuenta...</span>
            <span v-else>Crear cuenta</span>
          </button>
        </form>

        <p class="text-center text-sm text-gray-500 mt-6">
          ¿Ya tienes cuenta?
          <router-link to="/login" class="text-primary-600 font-medium hover:text-primary-700">
            Inicia sesión
          </router-link>
        </p>
      </div>
    </div>
  </div>
</template>
