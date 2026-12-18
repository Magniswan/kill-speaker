import Index from './index.vue'

export default class SpeakerPage extends $falcon.Page {
  onLoad(options) {
    super.onLoad(options)
    this.setRootComponent(Index)
  }

  beforeVueInstantiate(Vue) {
    Vue.prototype.speakerWorkspace = globalThis.$workspace
  }

  onShow() {
    super.onShow()
    if (this.$root) this.$root.resume()
  }

  onHide() {
    if (this.$root) this.$root.suspend()
    super.onHide()
  }

  onUnload() {
    if (this.$root) this.$root.suspend()
    super.onUnload()
  }
}
