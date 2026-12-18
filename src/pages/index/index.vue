<template>
  <div :class="compact ? 'page compact' : 'page'">
    <div class="content">
      <text class="title">扬声器控制</text>
      <text class="status">{{ statusLabel }}</text>
      <text class="detail">{{ message || '蓝牙音频独立输出' }}</text>
    </div>
    <div :class="compact ? 'actions column' : 'actions'">
      <div :class="busy || !route ? 'button disabled' : 'button primary'" @click="toggleSpeaker">
        <text class="button-text">{{ route === 'ready' ? '关闭扬声器' : '恢复扬声器' }}</text>
      </div>
      <div :class="busy || !boot || boot === 'unavailable' ? 'button disabled' : 'button secondary'" @click="toggleBoot">
        <text class="button-text">{{ bootLabel }}</text>
      </div>
    </div>
  </div>
</template>

<script>
import { start, pollResult } from 'speaker_control'
import { displayLayout } from '../../layout'

const errors = {
  boot: '无法更改开机设置',
  busy: '操作正在进行，请稍后重试',
  command: '无法运行控制程序',
  permission: '当前应用没有控制权限',
  route: '无法更改或读取扬声器线路',
  unsupported: '当前设备或固件不支持'
}

export default {
  data() {
    return { compact: displayLayout().compact, route: '', boot: '', busy: false, message: '' }
  },
  computed: {
    statusLabel() {
      if (this.busy) return '正在处理…'
      if (this.route === 'blocked') return '板载扬声器已禁用'
      if (this.route === 'interrupted') return '禁用进程已退出，请恢复扬声器'
      if (this.route === 'ready') return '板载扬声器可用'
      return '扬声器状态未知'
    },
    bootLabel() {
      if (this.boot === 'on') return '开机自动关闭  ·  已开启'
      if (this.boot === 'off') return '开机自动关闭  ·  已关闭'
      return '开机设置不可用'
    }
  },
  mounted() {
    this.resume()
  },
  beforeDestroy() {
    this.suspend()
  },
  methods: {
    resume() {
      if (!this.timer) this.run('status')
    },
    suspend() {
      clearTimeout(this.timer)
      this.timer = null
      this.busy = false
    },
    toggleSpeaker() {
      if (!this.busy && this.route) this.run(this.route === 'ready' ? 'disable' : 'restore')
    },
    toggleBoot() {
      if (!this.busy && (this.boot === 'on' || this.boot === 'off')) {
        this.run(this.boot === 'on' ? 'auto-off' : 'auto-on')
      }
    },
    run(action) {
      this.message = ''
      this.busy = true
      try {
        start(this.speakerWorkspace || globalThis.$workspace, action)
        this.timer = setTimeout(() => this.readResult(), 40)
      } catch (error) {
        this.busy = false
        this.message = errors.command
      }
    },
    readResult() {
      const output = pollResult()
      if (output === null) {
        this.timer = setTimeout(() => this.readResult(), 40)
        return
      }
      this.timer = null
      this.busy = false
      const values = (output || 'error command').trim().split(' ')
      if (values[0] === 'error') {
        this.message = errors[values[1]] || errors.command
        return
      }
      this.route = values[0]
      this.boot = values[1]
    }
  }
}
</script>

<style scoped>
.page { flex: 1; justify-content: center; padding: 20px 34px; background-color: #101b29; }
.compact { padding: 20px; }
.content { margin-bottom: 14px; }
.title { color: #bbd4f2; font-size: 20px; lines: 1; }
.status { color: #ffffff; font-size: 32px; margin-top: 7px; lines: 1; }
.detail { color: #b5c8dd; font-size: 17px; margin-top: 6px; lines: 2; }
.actions { flex-direction: row; }
.column { flex-direction: column; }
.button { height: 48px; min-width: 163px; margin-right: 8px; margin-top: 8px; padding: 0 15px; border-radius: 8px; justify-content: center; align-items: center; }
.primary { background-color: #244cb1; }
.secondary { background-color: #2c3e54; }
.disabled { background-color: #334152; }
.button-text { color: #ffffff; font-size: 18px; lines: 1; }
</style>
