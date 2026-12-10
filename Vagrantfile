# Cyber Range "Nexora" - Proyecto Integrador Pentesting (UV)
# Tipo: Híbrido (VMs + prototipo Pi Zero BadUSB conectado a la red del range)
# Red interna 10.10.10.0/24 para movimiento lateral entre nodos (private_network).
# Adaptador puente (public_network) para exponer los objetivos en la red del AP del docente,
# de modo que el equipo atacante los alcance. Ajusta bridge: "wlp1s0" a tu interfaz hacia el AP.

Vagrant.configure("2") do |config|

  # ---------- NODO LINUX (objetivo principal) ----------
  config.vm.define "linux" do |linux|
    linux.vm.box = "bento/ubuntu-20.04"
    linux.vm.hostname = "srv-nexora"
    linux.vm.network "private_network", ip: "10.10.10.10"
    # Puente al AP (clase). Comentado para prueba local host-only. Descomentar el dia de la clase
    # y ajustar "wlp1s0" a tu interfaz real hacia el AP (ip addr / ip route para identificarla).
    linux.vm.network "public_network", bridge: "wlp1s0"
    linux.vm.provider "virtualbox" do |vb|
      vb.name = "range-linux-nexora"
      vb.memory = 2048
      vb.cpus = 2
    end
    linux.vm.provision "ansible" do |a|
      a.playbook = "ansible/linux.yml"
    end
  end

  # ---------- NODO WINDOWS (Server 2008 R2, EternalBlue) ----------
  # Box: Metasploitable3 Win2k8 (se construye con Packer o se importa; ver README).
  config.vm.define "windows" do |win|
    win.vm.box = "rapid7/metasploitable3-win2k8"
    win.vm.hostname = "win-nexora"
    win.vm.communicator = "winrm"
    win.vm.network "private_network", ip: "10.10.10.20"
    # Puente al AP (clase). Comentado para prueba local host-only. Descomentar el dia de la clase
    # y ajustar "wlp1s0" a tu interfaz real hacia el AP (ip addr / ip route para identificarla).
    win.vm.network "public_network", bridge: "wlp1s0"
    win.vm.provider "virtualbox" do |vb|
      vb.name = "range-windows-nexora"
      vb.memory = 4096
      vb.cpus = 2
      vb.gui = false
      # Elemento 16 (vulnerabilidad fisica/hardware, punto 5.3): puerto USB de la
      # laptop anfitriona sin control de dispositivos. Filtro SIN vendorid/productid
      # => VirtualBox pasa a esta VM CUALQUIER dispositivo USB que se conecte al host
      # mientras la VM esta encendida, sin importar cual prototipo traiga el pentester.
      vb.customize ["modifyvm", :id, "--usb", "on"]
      vb.customize ["modifyvm", :id, "--usbxhci", "on"]
      vb.customize ["usbfilter", "add", "0",
        "--target", :id,
        "--name", "Cualquier dispositivo USB (sin filtro)"]
    end
    win.vm.provision "ansible" do |a|
      a.playbook = "ansible/windows.yml"
    end
  end

end
