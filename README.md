# christmas-mashup
Christmas-themed Linux and DevOps challenge with Vagrant virtual machines.

## Вимоги до робочого середовища

Для розгортання та запуску інфраструктури проєкту необхідно встановити:

- **Git** — для клонування репозиторію.
- **Vagrant** — для створення та керування віртуальними машинами.
- **VirtualBox** — провайдер віртуалізації для Vagrant.

Додаткові вимоги:

- доступ до інтернету для завантаження базових образів віртуальних машин;
- щонайменше 6 ГБ вільної оперативної пам'яті для одночасної роботи трьох віртуальних машин;
- достатньо вільного місця на диску для зберігання образів і віртуальних машин.

### Доступ до репозиторію

Якщо репозиторій публічний, для його клонування достатньо мати посилання. Обліковий запис GitHub та додаткові права доступу не потрібні.

### Початок роботи

Після встановлення необхідного програмного забезпечення клонуйте репозиторій:

```bash
git clone https://github.com/phpspec2-alt/christmas-mashup.git
cd christmas-mashup/infrastructure
vagrant up
```

Після цього кожен зможе працювати зі своїми машинами:

```bash
vagrant status
vagrant ssh vm1
vagrant ssh router
vagrant ssh vm3
```

### Процедура оновлення образів

```bash
cd christmas-mashup
git pull
cd infrastructure
vagrant destroy -f
# Передача паролів юзерів для БД на ВМ3
set -a; source .env.local; set +a
vagrant up
```
### Процедура використання гілки розробки

Спочатку треба переконатися, що в робочій копії немає незакомічених змін, які можуть завадити перемиканню:

```bash
git status
```

Далі переключитися на гілку:

```bash
git fetch origin
git checkout review/grading-revised
```
Команда git fetch origin оновлює список віддалених гілок. Якщо гілка є лише на віддаленому репозиторії, git checkout створить локальну гілку, яка відстежує origin/review/grading-revised.

Після цього оновити її до останньої версії:

```bash
git pull
```

### Збірка базових боксів

Два бокси збираються окремо і підключаються до квесту через `infrastructure/Vagrantfile`. Вони містять лише те, що не змінюється від завдання до завдання: пакети, без налаштованої бази й користувачів.

| Бокс | Ім'я в Vagrant | Вміст | Скрипт збірки |
|---|---|---|---|
| Router | `christmas-mashup/ol9-mysql-client` | клієнт MySQL 8.0 | `infrastructure/box/router/build.sh` |
| VM3 | `christmas-mashup/ol9-percona-mysql84` | Percona Server 8.4 (порожня база, сервіс вимкнений) | `infrastructure/box/vm3/build.sh` |

Запуск (з будь-якого місця проєкту, скрипт сам переходить у потрібний каталог):

```bash
bash infrastructure/box/router/build.sh
bash infrastructure/box/vm3/build.sh
```

Збірка піднімає тимчасову ВМ `build-router` або `build-vm3`, перевіряє вміст, пакує її в `.box`, реєструє в Vagrant і знищує тимчасову ВМ. Образ Percona важить близько 600 МБ, тому його краще збирати один раз і не запускати без потреби.

Перевірити, що бокс зареєстровано:

```bash
vagrant box list
```

Очікувати `christmas-mashup/ol9-mysql-client` і `christmas-mashup/ol9-percona-mysql84`.

Налаштування бази (`celebrations`, користувачі `dbuser` і `greeting_init`, паролі) виконує `infrastructure/provisioning/mysql-db-setup.sh` під час `vagrant up` для `vm3`. Паролі беруться з `infrastructure/.env.local`, який лежить у репозиторії, тож перед `vagrant up` або `vagrant provision vm3` завантажте його.
