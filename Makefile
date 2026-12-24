COMPOSE	= docker compose -f srcs/docker-compose.yml
DATA	= /home/aakpinar/data

all:
	mkdir -p $(DATA)/mariadb $(DATA)/wordpress $(DATA)/portainer
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

clean:
	$(COMPOSE) down --rmi all

fclean:
	$(COMPOSE) down --rmi all --volumes
	sudo rm -rf $(DATA)

re: fclean all

ps:
	$(COMPOSE) ps

logs:
	$(COMPOSE) logs

.PHONY: all down clean fclean re ps logs
