import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '../stores/auth'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    // Auth
    {
      path: '/login',
      name: 'login',
      component: () => import('../views/auth/LoginView.vue'),
      meta: { requiresGuest: true }
    },
    {
      path: '/registro',
      name: 'registro',
      component: () => import('../views/auth/RegisterView.vue'),
      meta: { requiresGuest: true }
    },

    // App layout wrapper
    {
      path: '/',
      component: () => import('../layouts/AppLayout.vue'),
      meta: { requiresAuth: true },
      children: [
        // Shared
        { path: '', redirect: '/dashboard' },
        {
          path: 'dashboard',
          name: 'dashboard',
          component: () => import('../views/DashboardView.vue'),
          meta: { requiresAuth: true }
        },
        {
          path: 'perfil',
          name: 'perfil',
          component: () => import('../views/PerfilView.vue'),
          meta: { requiresAuth: true }
        },

        // Productor routes
        {
          path: 'biohuertos',
          name: 'biohuertos',
          component: () => import('../views/producer/BiohuertosView.vue'),
          meta: { requiresAuth: true, roles: ['productor', 'admin'] }
        },
        {
          path: 'cultivos',
          name: 'cultivos',
          component: () => import('../views/producer/CultivosView.vue'),
          meta: { requiresAuth: true, roles: ['productor', 'admin'] }
        },
        {
          path: 'monitoreo',
          name: 'monitoreo',
          component: () => import('../views/producer/MonitoreoView.vue'),
          meta: { requiresAuth: true, roles: ['productor', 'admin'] }
        },
        {
          path: 'alertas',
          name: 'alertas',
          component: () => import('../views/producer/AlertasView.vue'),
          meta: { requiresAuth: true, roles: ['productor', 'admin'] }
        },
        {
          path: 'diagnostico',
          name: 'diagnostico',
          component: () => import('../views/producer/DiagnosticoView.vue'),
          meta: { requiresAuth: true, roles: ['productor', 'admin'] }
        },
        {
          path: 'cosechas',
          name: 'cosechas',
          component: () => import('../views/producer/CosechasView.vue'),
          meta: { requiresAuth: true, roles: ['productor', 'admin'] }
        },
        {
          path: 'trazabilidad',
          name: 'trazabilidad',
          component: () => import('../views/producer/TrazabilidadView.vue'),
          meta: { requiresAuth: true, roles: ['productor', 'admin'] }
        },
        {
          path: 'reportes',
          name: 'reportes',
          component: () => import('../views/producer/ReportesView.vue'),
          meta: { requiresAuth: true, roles: ['productor', 'admin'] }
        },

        // Comprador routes
        {
          path: 'mercado',
          name: 'mercado',
          component: () => import('../views/buyer/MercadoView.vue'),
          meta: { requiresAuth: true }
        },

        // Admin routes
        {
          path: 'admin',
          name: 'admin',
          component: () => import('../views/admin/AdminView.vue'),
          meta: { requiresAuth: true, roles: ['admin'] }
        },
      ]
    },

    // Catch all
    { path: '/:pathMatch(.*)*', redirect: '/' }
  ]
})

router.beforeEach(async (to, _from, next) => {
  const auth = useAuthStore()

  if (auth.loading) {
    await auth.init()
  }

  if (to.meta.requiresGuest && auth.isAuthenticated) {
    return next('/dashboard')
  }

  if (to.meta.requiresAuth && !auth.isAuthenticated) {
    return next('/login')
  }

  if (to.meta.roles && auth.profile) {
    const allowed = (to.meta.roles as string[]).includes(auth.profile.role)
    if (!allowed) {
      return next('/dashboard')
    }
  }

  next()
})

export default router
