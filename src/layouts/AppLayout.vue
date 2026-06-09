<script setup lang="ts">
import { ref, computed } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { useAuthStore } from '../stores/auth'

const auth = useAuthStore()
const router = useRouter()
const route = useRoute()
const sidebarOpen = ref(false)

const producerNav = [
  { name: 'Dashboard', path: '/dashboard', icon: '🏠' },
  { name: 'Biohuertos', path: '/biohuertos', icon: '🌿' },
  { name: 'Cultivos', path: '/cultivos', icon: '🌱' },
  { name: 'Monitoreo', path: '/monitoreo', icon: '📊' },
  { name: 'Alertas', path: '/alertas', icon: '🔔' },
  { name: 'Diagnóstico IA', path: '/diagnostico', icon: '🔬' },
  { name: 'Cosechas', path: '/cosechas', icon: '🥬' },
  { name: 'Trazabilidad', path: '/trazabilidad', icon: '♻️' },
  { name: 'Reportes', path: '/reportes', icon: '📋' },
  { name: 'Mercado', path: '/mercado', icon: '🛒' },
]

const buyerNav = [
  { name: 'Dashboard', path: '/dashboard', icon: '🏠' },
  { name: 'Mercado', path: '/mercado', icon: '🛒' },
]

const adminNav = [
  { name: 'Dashboard', path: '/dashboard', icon: '🏠' },
  { name: 'Biohuertos', path: '/biohuertos', icon: '🌿' },
  { name: 'Cultivos', path: '/cultivos', icon: '🌱' },
  { name: 'Monitoreo', path: '/monitoreo', icon: '📊' },
  { name: 'Alertas', path: '/alertas', icon: '🔔' },
  { name: 'Diagnóstico IA', path: '/diagnostico', icon: '🔬' },
  { name: 'Cosechas', path: '/cosechas', icon: '🥬' },
  { name: 'Trazabilidad', path: '/trazabilidad', icon: '♻️' },
  { name: 'Reportes', path: '/reportes', icon: '📋' },
  { name: 'Mercado', path: '/mercado', icon: '🛒' },
  { name: 'Administración', path: '/admin', icon: '⚙️' },
]

const navItems = computed(() => {
  if (auth.isAdmin) return adminNav
  if (auth.isProductor) return producerNav
  return buyerNav
})

const roleLabel = computed(() => {
  if (auth.isAdmin) return 'Admin'
  if (auth.isProductor) return 'Productor'
  return 'Comprador'
})

const roleBadgeClass = computed(() => {
  if (auth.isAdmin) return 'bg-red-100 text-red-700'
  if (auth.isProductor) return 'bg-primary-100 text-primary-700'
  return 'bg-blue-100 text-blue-700'
})

function isActive(path: string) {
  if (path === '/dashboard') return route.path === '/dashboard'
  return route.path.startsWith(path)
}

async function logout() {
  await auth.signOut()
  router.push('/login')
}
</script>

<template>
  <div class="flex h-screen bg-gray-50 overflow-hidden">
    <!-- Overlay mobile -->
    <div
      v-if="sidebarOpen"
      class="fixed inset-0 bg-black/40 z-20 lg:hidden"
      @click="sidebarOpen = false"
    />

    <!-- Sidebar -->
    <aside
      class="fixed lg:static inset-y-0 left-0 z-30 w-64 bg-white border-r border-gray-100 flex flex-col transition-transform duration-300 lg:translate-x-0"
      :class="sidebarOpen ? 'translate-x-0' : '-translate-x-full'"
    >
      <!-- Logo -->
      <div class="flex items-center gap-3 px-5 py-5 border-b border-gray-100">
        <div class="w-9 h-9 rounded-xl bg-primary-600 flex items-center justify-center text-white text-lg font-bold flex-shrink-0">
          🌿
        </div>
        <div>
          <div class="text-sm font-bold text-gray-900 leading-tight">BioHuertos</div>
          <div class="text-xs text-gray-400">USAT 2026</div>
        </div>
      </div>

      <!-- User info -->
      <div class="px-4 py-3 border-b border-gray-100">
        <div class="flex items-center gap-3 p-2 rounded-lg bg-gray-50">
          <div class="w-8 h-8 rounded-full bg-primary-100 flex items-center justify-center text-primary-700 font-semibold text-sm flex-shrink-0">
            {{ (auth.profile?.nombre?.[0] ?? '?').toUpperCase() }}
          </div>
          <div class="min-w-0">
            <div class="text-xs font-semibold text-gray-900 truncate">{{ auth.fullName || auth.user?.email }}</div>
            <span class="text-xs px-1.5 py-0.5 rounded-full font-medium" :class="roleBadgeClass">{{ roleLabel }}</span>
          </div>
        </div>
      </div>

      <!-- Nav -->
      <nav class="flex-1 overflow-y-auto px-3 py-3 space-y-0.5">
        <router-link
          v-for="item in navItems"
          :key="item.path"
          :to="item.path"
          class="sidebar-link"
          :class="isActive(item.path) ? 'sidebar-link-active' : 'sidebar-link-inactive'"
          @click="sidebarOpen = false"
        >
          <span class="text-base leading-none">{{ item.icon }}</span>
          <span>{{ item.name }}</span>
        </router-link>
      </nav>

      <!-- Footer -->
      <div class="px-3 py-3 border-t border-gray-100 space-y-0.5">
        <router-link
          to="/perfil"
          class="sidebar-link"
          :class="isActive('/perfil') ? 'sidebar-link-active' : 'sidebar-link-inactive'"
          @click="sidebarOpen = false"
        >
          <span class="text-base">👤</span>
          <span>Mi Perfil</span>
        </router-link>
        <button
          class="sidebar-link sidebar-link-inactive w-full text-left text-red-600 hover:bg-red-50 hover:text-red-700"
          @click="logout"
        >
          <span class="text-base">🚪</span>
          <span>Cerrar sesión</span>
        </button>
      </div>
    </aside>

    <!-- Main content -->
    <div class="flex-1 flex flex-col min-w-0 overflow-hidden">
      <!-- Topbar -->
      <header class="bg-white border-b border-gray-100 px-4 py-3 flex items-center gap-3 lg:px-6">
        <button
          class="lg:hidden p-2 rounded-lg text-gray-500 hover:bg-gray-100 transition-colors"
          @click="sidebarOpen = !sidebarOpen"
        >
          <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 6h16M4 12h16M4 18h16"/>
          </svg>
        </button>
        <div class="flex-1 min-w-0">
          <div class="text-xs text-gray-400 truncate">
            Ecosistema Digital de Biohuertos Urbanos
          </div>
        </div>
        <div class="flex items-center gap-2">
          <router-link to="/alertas" v-if="auth.isProductor || auth.isAdmin" class="p-2 rounded-lg text-gray-500 hover:bg-gray-100 transition-colors relative">
            <span class="text-lg">🔔</span>
          </router-link>
          <router-link to="/perfil" class="w-8 h-8 rounded-full bg-primary-100 flex items-center justify-center text-primary-700 font-semibold text-sm cursor-pointer hover:bg-primary-200 transition-colors">
            {{ (auth.profile?.nombre?.[0] ?? '?').toUpperCase() }}
          </router-link>
        </div>
      </header>

      <!-- Page content -->
      <main class="flex-1 overflow-y-auto">
        <div class="p-4 lg:p-6 max-w-7xl mx-auto">
          <router-view />
        </div>
      </main>
    </div>
  </div>
</template>
