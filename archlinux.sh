#!/usr/bin/env bash

# make sure installer script isnt run as root
if [ "$(id -u)" = "0" ]; then
  echo -e "\nThis script must not be run as root\n" 1>&2
  exit 1

  # verify lsb_release installation
  if [ $(sudo pacman -Qq | grep lsb-release) != 'lsb-release' ]; then
    yay -S lsb-release
  fi

  # archlinux usage warning
  if [[ $(lsb_release -is) != 'Arch' ]]; then
    echo -e "\nThis script was designed for Archlinux distributions. Press [Enter] to proceed. Otherwise, press Ctrl+c to exit installer.\n";
    read;
  fi
fi

# update apt index
CHOMPER_PATH="~/chomper"

sudo pacman -Syu;

# check for chomper dir, in case script is run multiple times
if [ -d "$CHOMPER_PATH" ]; then
  echo -e "\nChomper directory detected. Remove the directory with '$ rm -rf ~/chomper' to use this script.\n";
  exit 1;
else
  echo -e "\nInstalling dependencies...\n";
  sudo pacman -Sy git devtools curl zlib haskell-bz2 sqlite readline ncurses openssl gdbm python-pip nss screen;
fi

cd ~/ && git clone https://github.com/aniketpanjwani/chomper.git;
cd chomper;

if [ ":$PATH:" != *":/home/$USER/chomper/bin"* ]; then
  echo 'export PATH=$PATH:/home/$USER/chomper/bin' >> ~/.bashrc
  echo 'export PATH=$PATH:/home/$USER/chomper/bin' >> ~/.bash_profile
  echo -e "\nAdded Chomper to PATH.\n"
else
  echo -e "\nChomper is already on PATH.\n"
fi

# Install pyenv
PYTHONENV_PATH="~/.pyenv"
if [ -d "$PYTHONENV_PATH" ]; then 
  echo "$PYTHONENV_PATH directory exists."
else
  git clone https://github.com/pyenv/pyenv.git ~/.pyenv
  echo 'export PYENV_ROOT="$HOME/.pyenv"' >> ~/.bashrc
  echo 'export PATH="$PYENV_ROOT/bin:$PATH"' >> ~/.bashrc
  echo 'export PYENV_ROOT="$HOME/.pyenv"' >> ~/.bash_profile
  echo 'export PATH="$PYENV_ROOT/bin:$PATH"' >> ~/.bash_profile
  source ~/.bashrc
  source ~/.bash_profile
fi

exec $SHELL -l
pyenv install 3.10.4

# Install pipenv and virtual environment
sudo -H pip install -U pipenv # Install pipenv
pipenv install --dev --python 3.10.4 # Install packages

# Install certificates
screen -d -m pipenv run mitmdump
sleep 2
pkill -f mitmdump # Generate certificates
openssl x509 -outform der -in /home/$USER/.mitmproxy/mitmproxy-ca.pem -out /home/$USER/.mitmproxy/mitmproxy-ca.crt
sudo cp /home/$USER/.mitmproxy/mitmproxy-ca.crt /usr/local/share/ca-certificates/mitmproxy-ca.crt # Install root certificates
sudo update-ca-certificates
sudo sh ./chomper/certs.sh # Make browsers recognize root certificates

# Enable ip forwarding
sudo sysctl -w net.ipv4.ip_forward=1 # Enable ipv4 forwarding
sudo sysctl -w net.ipv6.conf.all.forwarding=1 # Enable ipv6 forwarding
sudo sysctl -p # Lock in new ip forwarding settings.
