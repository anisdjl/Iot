IP = 192.168.56.110

up:
	vagrant up
app1:
	curl -H "Host: app1.com" http://$(IP)

app2:
	curl -H "Host: app2.com" http://$(IP)

app3:
	curl http://$(IP)

.PHONY: up app1 app2 app3
