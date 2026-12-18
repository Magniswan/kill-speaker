import { displayLayout } from './layout'

export default class App extends $falcon.App {
  onLaunch(options) {
    super.onLaunch(options)
    this.setViewPort(displayLayout().viewport)
  }
}
